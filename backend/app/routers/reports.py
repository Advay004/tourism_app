from __future__ import annotations

from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_roles
from ..models import MembershipApplication, Payment, Subscription, User

router = APIRouter(tags=["reports"])


@router.get("/reports/summary")
def reports_summary(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("president", "secretary", "treasurer", "auditor")),
) -> dict:
    total_members = db.scalar(select(func.count()).select_from(User)) or 0
    active_members = db.scalar(select(func.count()).select_from(User).where(User.is_activated.is_(True))) or 0
    pending_apps = db.scalar(select(func.count()).select_from(MembershipApplication).where(MembershipApplication.status.in_(["submitted", "under_review", "provisional"]))) or 0
    total_collected = db.scalar(select(func.coalesce(func.sum(Payment.amount), 0)).where(Payment.status == "verified")) or 0
    outstanding = db.scalar(select(func.coalesce(func.sum(Subscription.amount), 0)).where(Subscription.status.in_(["due", "overdue"]))) or 0
    return {
        "data": {
            "total_members": total_members,
            "active_members": active_members,
            "pending_applications": pending_apps,
            "total_collected": total_collected,
            "outstanding_subscriptions": outstanding,
        }
    }


__all__ = ["router"]