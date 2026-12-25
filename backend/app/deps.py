from collections.abc import Callable

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jwt import InvalidTokenError
from sqlalchemy import select
from sqlalchemy.orm import Session

from .database import get_db
from .models import AuthSession, RecordAccessGrant, User, utcnow
from .security import decode_access_token
from .timeutils import is_expired

bearer_scheme = HTTPBearer(auto_error=False)

_UNAUTHORIZED = HTTPException(
    status_code=status.HTTP_401_UNAUTHORIZED,
    detail="Your session is invalid or has expired. Please sign in again.",
    headers={"WWW-Authenticate": "Bearer"},
)


def get_current_session(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: Session = Depends(get_db),
) -> tuple[User, AuthSession]:
    if credentials is None or not credentials.credentials.strip():
        raise _UNAUTHORIZED

    try:
        payload = decode_access_token(credentials.credentials)
    except InvalidTokenError:
        raise _UNAUTHORIZED from None

    user_id = payload.get("sub")
    jti = payload.get("jti")

    if not user_id or not jti:
        raise _UNAUTHORIZED

    session = db.get(AuthSession, jti)
    if session is None or session.revoked_at is not None:
        raise _UNAUTHORIZED

    if session.user_id != user_id or is_expired(session.expires_at):
        raise _UNAUTHORIZED

    user = db.get(User, user_id)
    if user is None or not user.is_activated:
        raise _UNAUTHORIZED

    if user.is_suspended:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Your account has been suspended. Please contact the administrator.",
        )

    return user, session


def get_current_user(
    current: tuple[User, AuthSession] = Depends(get_current_session),
) -> User:
    return current[0]


def get_user_roles(user: User) -> set[str]:
    return set(user.roles)


def user_has_any_role(user: User, *roles: str) -> bool:
    user_roles = get_user_roles(user)
    # President and secretary are association-wide administrators. Treat either
    # role as satisfying every feature-level role check.
    if user_roles & {"president", "secretary"}:
        return True
    return bool(user_roles & set(roles))


def active_record_ids(db: Session, user: User, record_type: str) -> set[str]:
    rows = db.scalars(
        select(RecordAccessGrant.record_id).where(
            RecordAccessGrant.user_id == user.id,
            RecordAccessGrant.record_type == record_type,
            RecordAccessGrant.revoked_at.is_(None),
            RecordAccessGrant.expires_at > utcnow(),
        )
    ).all()
    return set(rows)


def has_record_access(
    db: Session, user: User, record_type: str, record_id: str
) -> bool:
    return record_id in active_record_ids(db, user, record_type)


def require_roles(*roles: str) -> Callable[..., User]:
    allowed = set(roles)

    def dependency(user: User = Depends(get_current_user)) -> User:
        if not user_has_any_role(user, *allowed):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Your role does not allow this action.",
            )
        return user

    return dependency


__all__ = [
    "bearer_scheme",
    "get_current_session",
    "get_current_user",
    "get_user_roles",
    "active_record_ids",
    "has_record_access",
    "require_roles",
    "user_has_any_role",
]
