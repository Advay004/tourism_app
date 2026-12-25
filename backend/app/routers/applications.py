from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import active_record_ids, require_roles, user_has_any_role
from ..models import MembershipApplication, User
from ..schemas import ApplicationCreateRequest

router = APIRouter(tags=["applications"])


@router.get("/applications")
def list_applications(
    db: Session = Depends(get_db),
    user: User = Depends(
        require_roles(
            "president",
            "secretary",
            "executive_committee",
            "auditor",
            "applicant",
        )
    ),
) -> dict:
    if user_has_any_role(user, "president", "secretary"):
        rows = db.scalars(select(MembershipApplication)).all()
    else:
        visible = []
        if "applicant" in user.roles:
            visible.append(MembershipApplication.mobile == user.mobile)
        if "executive_committee" in user.roles or "auditor" in user.roles:
            record_ids = active_record_ids(db, user, "application")
            if record_ids:
                visible.append(MembershipApplication.id.in_(record_ids))
        rows = (
            db.scalars(select(MembershipApplication).where(or_(*visible))).all()
            if visible
            else []
        )
    return {"data": [{"id": a.id, "applicant_name": a.applicant_name, "mobile": a.mobile, "property_name": a.property_name, "status": a.status, "created_at": a.created_at.isoformat()} for a in rows]}


@router.post("/applications", status_code=201)
def submit_application(
    payload: ApplicationCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("applicant", "president", "secretary")),
) -> dict:
    if "applicant" in user.roles and not user_has_any_role(user, "president", "secretary"):
        if payload.mobile != user.mobile:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Applicants may submit applications only for their own account.",
            )
    app = MembershipApplication(
        applicant_name=payload.applicant_name.strip(),
        mobile=payload.mobile.strip(),
        property_name=payload.property_name.strip(),
        property_address=payload.property_address.strip(),
        room_count=payload.room_count,
    )
    db.add(app)
    db.commit()
    db.refresh(app)
    return {"message": "Application submitted.", "data": {"id": app.id}}


@router.post("/applications/{app_id}/review")
def review_application(
    app_id: str,
    decision: str,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles("secretary", "president")),
) -> dict:
    app = db.get(MembershipApplication, app_id)
    if app is None:
        raise HTTPException(status_code=404, detail="Application not found.")
    if decision not in ("under_review", "provisional", "approved", "rejected"):
        raise HTTPException(status_code=400, detail="Invalid decision.")
    if decision in ("approved", "rejected") and not user_has_any_role(actor, "president", "secretary"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Final application decisions require a President or Secretary account.",
        )
    app.status = decision
    db.commit()
    return {"message": f"Application marked {decision}."}


__all__ = ["router"]
