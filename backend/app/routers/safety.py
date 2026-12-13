from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user, require_roles
from ..models import SafetyIncident, User
from ..schemas import SafetyIncidentCreateRequest

router = APIRouter(tags=["safety"])


@router.get("/safety/incidents")
def list_incidents(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    if user.role in ("member", "representative", "applicant"):
        rows = db.scalars(select(SafetyIncident).where(SafetyIncident.reporter_id == user.id)).all()
    else:
        rows = db.scalars(select(SafetyIncident)).all()
    return {"data": [{"id": i.id, "reporter_id": i.reporter_id, "category": i.category, "description": i.description, "location": i.location, "status": i.status, "created_at": i.created_at.isoformat()} for i in rows]}


@router.post("/safety/incidents", status_code=201)
def report_incident(
    payload: SafetyIncidentCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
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
    _: User = Depends(require_roles("president", "secretary", "tech_coordinator")),
) -> dict:
    inc = db.get(SafetyIncident, incident_id)
    if inc is None:
        raise HTTPException(status_code=404, detail="Incident not found.")
    inc.status = status
    db.commit()
    return {"message": "Incident updated."}


__all__ = ["router"]