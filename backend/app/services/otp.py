import hashlib
import hmac
import logging
import secrets
from datetime import timedelta

from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from ..config import settings
from ..models import OtpCode
from ..timeutils import as_utc, is_expired, utcnow

PURPOSE_LOGIN = "login"
PURPOSE_RESET = "reset"
PURPOSE_ACTIVATION = "activation"

logger = logging.getLogger("cherai.otp")


def generate_code() -> str:
    return f"{secrets.randbelow(1_000_000):06d}"


def code_hash(mobile: str, purpose: str, code: str) -> str:
    message = f"{mobile}:{purpose}:{code}".encode()
    return hmac.new(
        settings.jwt_secret.encode(), message, hashlib.sha256
    ).hexdigest()


def _check_rate_limit(db: Session, mobile: str) -> None:
    window_start = utcnow() - timedelta(minutes=10)
    recent = db.scalar(
        select(func.count())
        .select_from(OtpCode)
        .where(
            OtpCode.mobile == mobile,
            OtpCode.created_at >= window_start,
        )
    )

    if (recent or 0) >= settings.otp_max_requests_per_10_min:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Too many OTP requests. Please try again later.",
        )


def issue_otp(db: Session, mobile: str, purpose: str) -> str:
    """Create and return a new OTP code for the given mobile/purpose."""
    _check_rate_limit(db, mobile)

    now = utcnow()

    # Invalidate older unconsumed codes for the same flow.
    stale = db.scalars(
        select(OtpCode).where(
            OtpCode.mobile == mobile,
            OtpCode.purpose == purpose,
            OtpCode.consumed_at.is_(None),
        )
    ).all()
    for entry in stale:
        entry.consumed_at = now

    code = generate_code()
    db.add(
        OtpCode(
            mobile=mobile,
            purpose=purpose,
            code_hash=code_hash(mobile, purpose, code),
            expires_at=now + timedelta(minutes=settings.otp_ttl_minutes),
        )
    )
    db.commit()

    if settings.expose_otp_in_response:
        # Development convenience: show the code in the server logs (and in
        # the JSON response) instead of sending an SMS.
        logger.info(
            "Development OTP for %s (%s): %s", mobile, purpose, code
        )

    return code


def verify_otp(
    db: Session, mobile: str, purpose: str, code: str
) -> tuple[bool, str]:
    entry = db.scalar(
        select(OtpCode)
        .where(
            OtpCode.mobile == mobile,
            OtpCode.purpose == purpose,
            OtpCode.consumed_at.is_(None),
        )
        .order_by(OtpCode.created_at.desc())
    )

    if entry is None:
        return False, "No active OTP found. Please request a new one."

    if is_expired(entry.expires_at):
        entry.consumed_at = utcnow()
        db.commit()
        return False, "OTP has expired. Please request a new one."

    if entry.attempts >= settings.otp_max_attempts:
        entry.consumed_at = utcnow()
        db.commit()
        return False, "Too many incorrect attempts. Request a new OTP."

    entry.attempts += 1
    expected = code_hash(mobile, purpose, code)

    if not hmac.compare_digest(entry.code_hash, expected):
        db.commit()
        return False, "Invalid OTP. Please try again."

    entry.consumed_at = utcnow()
    db.commit()

    return True, "OTP verified."


def otp_debug_payload(code: str) -> dict:
    """Extra response fields enabled only in development."""
    if not settings.expose_otp_in_response:
        return {}
    return {
        "debug_otp": code,
        "debug_note": "Development only. Never expose OTPs in production.",
    }


__all__ = [
    "PURPOSE_ACTIVATION",
    "PURPOSE_LOGIN",
    "PURPOSE_RESET",
    "as_utc",
    "issue_otp",
    "otp_debug_payload",
    "verify_otp",
]
