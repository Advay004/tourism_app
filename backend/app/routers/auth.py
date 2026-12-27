from __future__ import annotations

import secrets

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials
from jwt import InvalidTokenError
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import bearer_scheme, get_current_user
from ..models import AuthSession, Device, User, utcnow
from ..schemas import (
    ActivateRequest,
    ActivateVerifyRequest,
    ForgotPasswordRequest,
    LoginRequest,
    ProfileUpdateRequest,
    ResendOtpRequest,
    ResetPasswordRequest,
    VerifyOtpRequest,
)
from ..security import (
    create_access_token,
    decode_access_token,
    hash_password,
    verify_password,
)
from ..serializers import user_to_dict
from ..services.otp import (
    PURPOSE_ACTIVATION,
    PURPOSE_LOGIN,
    PURPOSE_RESET,
    issue_otp,
    otp_debug_payload,
    verify_otp,
)

router = APIRouter(prefix="/auth", tags=["auth"])

INVALID_CREDENTIALS = "Invalid mobile number or password."


def _find_user_by_mobile(db: Session, mobile: str) -> User | None:
    return db.scalar(select(User).where(User.mobile == mobile))


def _get_device(db: Session, user: User, device_id: str) -> Device | None:
    return db.scalar(
        select(Device).where(
            Device.user_id == user.id,
            Device.device_id == device_id,
        )
    )


def _mark_device_verified(db: Session, user: User, device_id: str) -> None:
    device = _get_device(db, user, device_id)
    now = utcnow()

    if device is None:
        device = Device(user_id=user.id, device_id=device_id, verified_at=now)
        db.add(device)
    else:
        device.verified_at = now

    # Keep only a short history of devices per account.
    stale = db.scalars(
        select(Device)
        .where(
            Device.user_id == user.id,
            Device.device_id != device_id,
            Device.verified_at.is_not(None),
        )
        .order_by(Device.created_at.desc())
    ).all()
    for old in stale[4:]:
        db.delete(old)

    db.commit()


def _issue_session(db: Session, user: User, device_id: str) -> str:
    jti = secrets.token_urlsafe(24)
    token, expires_at = create_access_token(user.id, jti)
    db.add(
        AuthSession(
            jti=jti,
            user_id=user.id,
            device_id=device_id,
            expires_at=expires_at,
        )
    )
    db.commit()
    return token


def _auth_payload(db: Session, user: User, device_id: str) -> dict:
    token = _issue_session(db, user, device_id)
    return {"token": token, "token_type": "bearer", "user": user_to_dict(user)}


def _ensure_not_suspended(user: User) -> None:
    if user.is_suspended:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Your account has been suspended. Please contact the administrator.",
        )


def _otp_response(code: str, message: str) -> dict:
    return {"message": message, "requires_otp": True, **otp_debug_payload(code)}


@router.post("/login")
def login(payload: LoginRequest, db: Session = Depends(get_db)) -> dict:
    user = _find_user_by_mobile(db, payload.mobile)

    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=INVALID_CREDENTIALS,
        )

    _ensure_not_suspended(user)

    if not user.is_activated or not user.password_hash:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=(
                "Your membership is not activated yet. "
                "Use Activate Account to set your password."
            ),
        )

    device = _get_device(db, user, payload.device_id)
    if device is not None and device.verified_at is not None:
        return _auth_payload(db, user, payload.device_id)

    code = issue_otp(db, user.mobile, PURPOSE_LOGIN)
    return _otp_response(
        code,
        "This device is not verified. Enter the OTP sent to your mobile.",
    )


@router.post("/verify-otp")
def verify_login_otp(
    payload: VerifyOtpRequest, db: Session = Depends(get_db)
) -> dict:
    user = _find_user_by_mobile(db, payload.mobile)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No account found for this mobile number.",
        )

    _ensure_not_suspended(user)

    ok, message = verify_otp(db, payload.mobile, PURPOSE_LOGIN, payload.otp)
    if not ok:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail=message
        )

    _mark_device_verified(db, user, payload.device_id)
    return _auth_payload(db, user, payload.device_id)


@router.post("/resend-otp")
def resend_otp(
    payload: ResendOtpRequest, db: Session = Depends(get_db)
) -> dict:
    user = _find_user_by_mobile(db, payload.mobile)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No account found for this mobile number.",
        )

    _ensure_not_suspended(user)

    code = issue_otp(db, user.mobile, PURPOSE_LOGIN)
    return _otp_response(code, "A new OTP has been sent to your mobile.")


@router.get("/me")
def me(user: User = Depends(get_current_user)) -> dict:
    return {"user": user_to_dict(user)}


@router.patch("/me")
def update_me(
    payload: ProfileUpdateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    if payload.mobile is not None and payload.mobile != user.mobile:
        existing = db.scalar(
            select(User).where(User.mobile == payload.mobile, User.id != user.id)
        )
        if existing is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="This mobile number is already registered to another member.",
            )
        user.mobile = payload.mobile
    if payload.name is not None:
        user.name = payload.name.strip()
    if payload.email is not None:
        user.email = payload.email.strip()

    db.commit()
    db.refresh(user)
    return {"message": "Profile updated.", "user": user_to_dict(user)}


@router.post("/logout")
def logout(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: Session = Depends(get_db),
) -> dict:
    if credentials is None or not credentials.credentials.strip():
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing bearer token.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    try:
        payload = decode_access_token(credentials.credentials)
    except InvalidTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Your session is invalid or has expired.",
            headers={"WWW-Authenticate": "Bearer"},
        ) from None

    jti = payload.get("jti")
    if jti:
        session = db.get(AuthSession, jti)
        if session is not None and session.revoked_at is None:
            session.revoked_at = utcnow()
            db.commit()

    return {"message": "Signed out."}


@router.post("/forgot-password")
def forgot_password(
    payload: ForgotPasswordRequest, db: Session = Depends(get_db)
) -> dict:
    user = _find_user_by_mobile(db, payload.mobile)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No account found for this mobile number.",
        )

    _ensure_not_suspended(user)

    code = issue_otp(db, user.mobile, PURPOSE_RESET)
    return _otp_response(code, "A password reset OTP has been sent.")


@router.post("/reset-password")
def reset_password(
    payload: ResetPasswordRequest, db: Session = Depends(get_db)
) -> dict:
    user = _find_user_by_mobile(db, payload.mobile)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No account found for this mobile number.",
        )

    _ensure_not_suspended(user)

    ok, message = verify_otp(db, payload.mobile, PURPOSE_RESET, payload.otp)
    if not ok:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail=message
        )

    user.password_hash = hash_password(payload.password)

    # Sign out every existing session after a password change.
    now = utcnow()
    for session in db.scalars(
        select(AuthSession).where(
            AuthSession.user_id == user.id,
            AuthSession.revoked_at.is_(None),
        )
    ).all():
        session.revoked_at = now

    db.commit()
    return {"message": "Password updated. Please sign in with the new password."}


def _pending_user(
    db: Session, mobile: str, membership_no: str
) -> User:
    user = _find_user_by_mobile(db, mobile)
    normalized = membership_no.strip().upper()

    if (
        user is None
        or user.member_id.strip().upper() != normalized
    ):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No membership matches this mobile number and member ID.",
        )

    _ensure_not_suspended(user)

    if user.is_activated and user.password_hash:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="This account is already activated. Please sign in.",
        )

    return user


@router.post("/activate")
def request_activation(
    payload: ActivateRequest, db: Session = Depends(get_db)
) -> dict:
    user = _pending_user(db, payload.mobile, payload.membership_no)
    code = issue_otp(db, user.mobile, PURPOSE_ACTIVATION)
    return _otp_response(code, "An activation OTP has been sent to your mobile.")


@router.post("/activate/verify")
def verify_activation(
    payload: ActivateVerifyRequest, db: Session = Depends(get_db)
) -> dict:
    user = _pending_user(db, payload.mobile, payload.membership_no)

    ok, message = verify_otp(
        db, payload.mobile, PURPOSE_ACTIVATION, payload.otp
    )
    if not ok:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail=message
        )

    user.password_hash = hash_password(payload.password)
    user.is_activated = True
    if user.membership_status.lower().startswith("pending"):
        user.membership_status = "Active"
    db.commit()

    _mark_device_verified(db, user, payload.device_id)
    return _auth_payload(db, user, payload.device_id)


__all__ = ["router"]
