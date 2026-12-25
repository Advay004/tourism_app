from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import active_record_ids, require_roles, user_has_any_role
from ..models import SafetyIncident, User
from ..schemas import SafetyIncidentCreateRequest

router = APIRouter(tags=["safety"])


@router.get("/safety/incidents")
def list_incidents(
    db: Session = Depends(get_db),
    user: User = Depends(
        require_roles(
            "president",
            "secretary",
            "executive_committee",
            "member",
            "auditor",
        )
    ),
) -> dict:
    if user_has_any_role(user, "president", "secretary"):
        rows = db.scalars(select(SafetyIncident)).all()
    else:
        visible = []
        if "member" in user.roles:
            visible.append(SafetyIncident.reporter_id == user.id)
        if "executive_committee" in user.roles or "auditor" in user.roles:
            record_ids = active_record_ids(db, user, "incident")
            if record_ids:
                visible.append(SafetyIncident.id.in_(record_ids))
        rows = (
            db.scalars(select(SafetyIncident).where(or_(*visible))).all()
            if visible
            else []
        )
    return {"data": [{"id": i.id, "reporter_id": i.reporter_id, "category": i.category, "description": i.description, "location": i.location, "status": i.status, "created_at": i.created_at.isoformat()} for i in rows]}


@router.post("/safety/incidents", status_code=201)
def report_incident(
    payload: SafetyIncidentCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(
        require_roles("member", "executive_committee", "secretary", "president")
    ),
) -> dict:
    inc = SafetyIncident(reporter_id=user.id, category=payload.category.strip(), description=payload.description.strip(), location=payload.location.strip())
    db.add(inc)
    db.commit()
    db.refresh(inc)
    return {"message": "Incident reported.", "data": {"id": inc.id}}


@router.patch("/safety/incidents/{incident_id}")
def update_incident(
    incident_id: str,
    status: str,
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("president", "secretary")),
) -> dict:
    inc = db.get(SafetyIncident, incident_id)
    if inc is None:
        raise HTTPException(status_code=404, detail="Incident not found.")
    inc.status = status
    db.commit()
    return {"message": "Incident updated."}


__all__ = ["router"]
