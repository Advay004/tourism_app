from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user, require_roles
from ..models import MembershipApplication, User
from ..schemas import ApplicationCreateRequest

router = APIRouter(tags=["applications"])


@router.get("/applications")
def list_applications(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    if user.role in ("applicant",):
        rows = db.scalars(select(MembershipApplication).where(MembershipApplication.mobile == user.mobile)).all()
    else:
        rows = db.scalars(select(MembershipApplication)).all()
    return {"data": [{"id": a.id, "applicant_name": a.applicant_name, "mobile": a.mobile, "property_name": a.property_name, "status": a.status, "admission_fee": a.admission_fee, "admission_fee_paid": a.admission_fee_paid, "created_at": a.created_at.isoformat()} for a in rows]}


@router.post("/applications", status_code=201)
def submit_application(
    payload: ApplicationCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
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
    _: User = Depends(require_roles("secretary", "executive_committee")),
) -> dict:
    app = db.get(MembershipApplication, app_id)
    if app is None:
        raise HTTPException(status_code=404, detail="Application not found.")
    if decision not in ("under_review", "provisional", "approved", "rejected"):
        raise HTTPException(status_code=400, detail="Invalid decision.")
    app.status = decision
    db.commit()
    return {"message": f"Application marked {decision}."}


@router.post("/applications/{app_id}/pay-admission")
def pay_admission(
    app_id: str,
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> dict:
    app = db.get(MembershipApplication, app_id)
    if app is None:
        raise HTTPException(status_code=404, detail="Application not found.")
    app.admission_fee_paid = True
    app.status = "approved"
    db.commit()
    return {"message": "Admission fee recorded. Account can be activated."}


__all__ = ["router"]