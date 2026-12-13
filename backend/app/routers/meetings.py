from __future__ import annotations

from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user, require_roles
from ..models import Meeting, MeetingRsvp, User

router = APIRouter(tags=["meetings"])


@router.get("/meetings")
def list_meetings(
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> dict:
    rows = db.scalars(select(Meeting).order_by(Meeting.scheduled_at)).all()
    return {"data": [{"id": m.id, "title": m.title, "agenda": m.agenda, "venue": m.venue, "scheduled_at": m.scheduled_at.isoformat(), "status": m.status, "minutes_url": m.minutes_url} for m in rows]}


@router.post("/meetings", status_code=201)
def create_meeting(
    title: str,
    agenda: str = "",
    venue: str = "",
    scheduled_at: str = "",
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("secretary")),
) -> dict:
    try:
        when = datetime.fromisoformat(scheduled_at)
    except ValueError:
        raise HTTPException(status_code=400, detail="Invalid scheduled_at (ISO format).")
    m = Meeting(title=title.strip(), agenda=agenda.strip(), venue=venue.strip(), scheduled_at=when, created_by=user.id)
    db.add(m)
    db.commit()
    db.refresh(m)
    return {"message": "Meeting created.", "data": {"id": m.id}}


@router.post("/meetings/{meeting_id}/authorise")
def authorise_meeting(
    meeting_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("president")),
) -> dict:
    m = db.get(Meeting, meeting_id)
    if m is None:
        raise HTTPException(status_code=404, detail="Meeting not found.")
    m.authorised_by = user.id
    m.status = "authorised"
    db.commit()
    return {"message": "Meeting authorised."}


@router.post("/meetings/{meeting_id}/rsvp")
def rsvp_meeting(
    meeting_id: str,
    status: str = "attending",
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    m = db.get(Meeting, meeting_id)
    if m is None:
        raise HTTPException(status_code=404, detail="Meeting not found.")
    existing = db.scalar(select(MeetingRsvp).where(MeetingRsvp.meeting_id == meeting_id, MeetingRsvp.user_id == user.id))
    if existing is None:
        r = MeetingRsvp(meeting_id=meeting_id, user_id=user.id, status=status)
        db.add(r)
    else:
        existing.status = status
    db.commit()
    return {"message": "RSVP recorded."}


@router.get("/meetings/{meeting_id}/rsvps")
def list_rsvps(
    meeting_id: str,
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("secretary", "president", "treasurer")),
) -> dict:
    rows = db.scalars(select(MeetingRsvp).where(MeetingRsvp.meeting_id == meeting_id)).all()
    return {"data": [{"user_id": r.user_id, "status": r.status} for r in rows]}


__all__ = ["router"]