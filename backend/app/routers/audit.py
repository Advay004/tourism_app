from __future__ import annotations

from fastapi import APIRouter, Depends
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import active_record_ids, get_user_roles, require_roles, user_has_any_role
from ..models import AuditLog, User

router = APIRouter(tags=["audit"])


@router.get("/audit/logs")
def list_audit_logs(
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("auditor", "president", "secretary", "system_admin")),
) -> dict:
    roles = get_user_roles(user)
    query = select(AuditLog)
    if not user_has_any_role(user, "president", "secretary"):
        visible = []
        if "system_admin" in roles:
            visible.append(
                AuditLog.action.in_(
                    {
                        "login",
                        "logout",
                        "failed_login",
                        "role_assigned",
                        "role_removed",
                        "account_suspended",
                        "account_reactivated",
                        "record_access_granted",
                        "record_access_revoked",
                    }
                )
            )
        if "auditor" in roles:
            audit_ids = active_record_ids(db, user, "audit_log")
            if audit_ids:
                visible.append(AuditLog.id.in_(audit_ids))
        query = query.where(or_(*visible)) if visible else query.where(False)
    rows = db.scalars(query.order_by(AuditLog.created_at.desc())).all()
    return {"data": [{"id": a.id, "actor_id": a.actor_id, "action": a.action, "target_type": a.target_type, "target_id": a.target_id, "details": a.details, "created_at": a.created_at.isoformat()} for a in rows]}


def record_audit(db: Session, actor_id: str | None, action: str, target_type: str = "", target_id: str = "", details: str = "") -> None:
    db.add(AuditLog(actor_id=actor_id, action=action, target_type=target_type, target_id=target_id, details=details))


__all__ = ["router", "record_audit"]
