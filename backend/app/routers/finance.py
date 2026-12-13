from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user, require_roles
from ..models import Payment, Subscription, User, WaiverRequest
from ..schemas import PaymentCreateRequest, SubscriptionCreateRequest, WaiverCreateRequest, WaiverDecisionRequest

router = APIRouter(tags=["finance"])

_ADMIN = ("president", "secretary", "treasurer", "tech_coordinator", "auditor")
_FINANCE_MGR = ("treasurer",)
_WAIVER_IMPL = ("president", "secretary")


@router.get("/subscriptions")
def list_subscriptions(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    if user.role in ("member", "representative"):
        rows = db.scalars(
            select(Subscription).where(Subscription.user_id == user.id)
        ).all()
    else:
        rows = db.scalars(select(Subscription)).all()
    return {"data": [{"id": s.id, "user_id": s.user_id, "period": s.period, "amount": s.amount, "status": s.status, "due_date": s.due_date} for s in rows]}


@router.post("/subscriptions", status_code=201)
def create_subscription(
    payload: SubscriptionCreateRequest,
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("secretary", "treasurer")),
) -> dict:
    sub = Subscription(
        user_id=payload.user_id,
        period=payload.period,
        amount=payload.amount,
        due_date=payload.due_date,
    )
    db.add(sub)
    db.commit()
    db.refresh(sub)
    return {"message": "Subscription created.", "data": {"id": sub.id}}


@router.get("/payments")
def list_payments(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    if user.role in ("member", "representative", "applicant"):
        rows = db.scalars(select(Payment).where(Payment.user_id == user.id)).all()
    else:
        rows = db.scalars(select(Payment)).all()
    return {"data": [{"id": p.id, "user_id": p.user_id, "amount": p.amount, "method": p.method, "reference": p.reference, "status": p.status, "receipt_no": p.receipt_no, "created_at": p.created_at.isoformat()} for p in rows]}


@router.post("/payments", status_code=201)
def record_payment(
    payload: PaymentCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    payment = Payment(
        user_id=user.id,
        subscription_id=payload.subscription_id,
        amount=payload.amount,
        method=payload.method,
        reference=payload.reference.strip(),
    )
    db.add(payment)
    db.commit()
    db.refresh(payment)
    return {"message": "Payment recorded. Awaiting verification.", "data": {"id": payment.id}}


@router.post("/payments/{payment_id}/verify")
def verify_payment(
    payment_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("treasurer")),
) -> dict:
    payment = db.get(Payment, payment_id)
    if payment is None:
        raise HTTPException(status_code=404, detail="Payment not found.")
    payment.status = "verified"
    payment.verified_by = user.id
    if not payment.receipt_no:
        payment.receipt_no = f"RCT-{payment.id[-6:].upper()}"
    # update subscription if linked
    if payment.subscription_id:
        sub = db.get(Subscription, payment.subscription_id)
        if sub is not None:
            sub.status = "paid"
    db.commit()
    return {"message": "Payment verified.", "receipt_no": payment.receipt_no}


@router.post("/payments/{payment_id}/reject")
def reject_payment(
    payment_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("treasurer")),
) -> dict:
    payment = db.get(Payment, payment_id)
    if payment is None:
        raise HTTPException(status_code=404, detail="Payment not found.")
    payment.status = "rejected"
    payment.verified_by = user.id
    db.commit()
    return {"message": "Payment rejected."}


@router.get("/waivers")
def list_waivers(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    if user.role in ("member", "representative"):
        rows = db.scalars(select(WaiverRequest).where(WaiverRequest.user_id == user.id)).all()
    else:
        rows = db.scalars(select(WaiverRequest)).all()
    return {"data": [{"id": w.id, "user_id": w.user_id, "reason": w.reason, "amount": w.amount, "status": w.status, "committee_decision": w.committee_decision, "implemented_by_president": w.implemented_by_president, "implemented_by_secretary": w.implemented_by_secretary, "recorded_by_treasurer": w.recorded_by_treasurer, "created_at": w.created_at.isoformat()} for w in rows]}


@router.post("/waivers", status_code=201)
def create_waiver(
    payload: WaiverCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    w = WaiverRequest(user_id=user.id, reason=payload.reason.strip(), amount=payload.amount)
    db.add(w)
    db.commit()
    db.refresh(w)
    return {"message": "Waiver request submitted.", "data": {"id": w.id}}


@router.post("/waivers/{waiver_id}/decision")
def decide_waiver(
    waiver_id: str,
    payload: WaiverDecisionRequest,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("executive_committee", "president", "secretary")),
) -> dict:
    w = db.get(WaiverRequest, waiver_id)
    if w is None:
        raise HTTPException(status_code=404, detail="Waiver request not found.")
    w.status = payload.decision  # approved or rejected
    w.committee_decision = payload.decision_note.strip()
    w.decided_by = user.id
    db.commit()
    return {"message": f"Waiver {payload.decision}."}


@router.post("/waivers/{waiver_id}/implement")
def implement_waiver(
    waiver_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    w = db.get(WaiverRequest, waiver_id)
    if w is None:
        raise HTTPException(status_code=404, detail="Waiver request not found.")
    if w.status != "approved":
        raise HTTPException(status_code=400, detail="Only approved waivers can be implemented.")
    if user.role == "president":
        w.implemented_by_president = True
    elif user.role == "secretary":
        w.implemented_by_secretary = True
    elif user.role == "treasurer":
        w.recorded_by_treasurer = True
        w.status = "implemented"
    else:
        raise HTTPException(status_code=403, detail="Your role cannot implement this waiver.")
    db.commit()
    return {"message": "Implementation recorded."}


__all__ = ["router"]