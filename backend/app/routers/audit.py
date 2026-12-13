from __future__ import annotations

from fastapi import APIRouter, Depends, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_roles
from ..models import AuditLog, User

router = APIRouter(tags=["audit"])


@router.get("/audit/logs")
def list_audit_logs(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("auditor", "president", "system_admin", "tech_coordinator")),
) -> dict:
    rows = db.scalars(select(AuditLog).order_by(AuditLog.created_at.desc())).all()
    return {"data": [{"id": a.id, "actor_id": a.actor_id, "action": a.action, "target_type": a.target_type, "target_id": a.target_id, "details": a.details, "created_at": a.created_at.isoformat()} for a in rows]}


def record_audit(db: Session, actor_id: str | None, action: str, target_type: str = "", target_id: str = "", details: str = "") -> None:
    db.add(AuditLog(actor_id=actor_id, action=action, target_type=target_type, target_id=target_id, details=details))


__all__ = ["router", "record_audit"]