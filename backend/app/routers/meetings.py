from __future__ import annotations

from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import active_record_ids, has_record_access, require_roles, user_has_any_role
from ..models import Meeting, MeetingRsvp, User
from ..schemas import MeetingCreateRequest

router = APIRouter(tags=["meetings"])


@router.get("/meetings")
def list_meetings(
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
    query = select(Meeting)
    if not user_has_any_role(user, "president", "secretary"):
        visible = []
        if user_has_any_role(user, "executive_committee", "member"):
            visible.append(Meeting.status.in_(("authorised", "completed")))
        if user_has_any_role(user, "executive_committee", "auditor"):
            meeting_ids = active_record_ids(db, user, "meeting")
            if meeting_ids:
                visible.append(Meeting.id.in_(meeting_ids))
        query = query.where(or_(*visible)) if visible else query.where(False)
    rows = db.scalars(query.order_by(Meeting.scheduled_at)).all()
    return {
        "data": [
            {
                "id": m.id,
                "title": m.title,
                "agenda": m.agenda,
                "venue": m.venue,
                "location": m.venue,
                "mode": m.meeting_mode,
                "link": m.meeting_link,
                "duration_minutes": m.duration_minutes,
                "scheduled_at": m.scheduled_at.isoformat(),
                "date": m.scheduled_at.date().isoformat(),
                "time": m.scheduled_at.strftime("%H:%M"),
                "status": m.status,
                "minutes_url": m.minutes_url,
            }
            for m in rows
        ]
    }


@router.post("/meetings", status_code=201)
def create_meeting(
    payload: MeetingCreateRequest | None = None,
    title: str | None = None,
    agenda: str = "",
    venue: str = "",
    scheduled_at: str = "",
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("president", "secretary")),
) -> dict:
    if payload is not None:
        title_value = payload.title.strip()
        mode = payload.mode
        location = payload.location.strip()
        when = datetime.combine(payload.date, payload.time)
        agenda_value = payload.agenda.strip()
        meeting_link = payload.link.strip() if payload.link else None
        duration = payload.duration_minutes
        if mode == "offline" and not location:
            raise HTTPException(
                status_code=422,
                detail="Location is required for offline meetings.",
            )
    else:
        if not title or not scheduled_at:
            raise HTTPException(
                status_code=422,
                detail="Provide meeting details in the request body.",
            )
        try:
            when = datetime.fromisoformat(scheduled_at)
        except ValueError:
            raise HTTPException(
                status_code=400, detail="Invalid scheduled_at (ISO format)."
            ) from None
        title_value = title.strip()
        mode = "offline"
        location = venue.strip()
        agenda_value = agenda.strip()
        meeting_link = None
        duration = 60

    meeting = Meeting(
        title=title_value,
        agenda=agenda_value,
        venue=location,
        meeting_mode=mode,
        meeting_link=meeting_link,
        duration_minutes=duration,
        scheduled_at=when,
        created_by=user.id,
    )
    db.add(meeting)
    db.commit()
    db.refresh(meeting)
    return {
        "message": "Meeting created.",
        "data": {
            "id": meeting.id,
            "title": meeting.title,
            "mode": meeting.meeting_mode,
            "location": meeting.venue,
            "date": meeting.scheduled_at.date().isoformat(),
            "time": meeting.scheduled_at.strftime("%H:%M"),
            "agenda": meeting.agenda,
            "link": meeting.meeting_link,
            "duration_minutes": meeting.duration_minutes,
            "status": meeting.status,
        },
    }


@router.post("/meetings/{meeting_id}/authorise")
def authorise_meeting(
    meeting_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("president", "secretary")),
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
    user: User = Depends(
        require_roles("president", "secretary", "executive_committee", "member")
    ),
) -> dict:
    m = db.get(Meeting, meeting_id)
    if m is None:
        raise HTTPException(status_code=404, detail="Meeting not found.")
    if m.status != "authorised":
        raise HTTPException(
            status_code=409,
            detail="RSVP is available only for authorised meetings.",
        )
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
    user: User = Depends(
        require_roles("secretary", "president", "executive_committee", "auditor")
    ),
) -> dict:
    if not user_has_any_role(user, "secretary", "president") and not has_record_access(
        db, user, "meeting", meeting_id
    ):
        raise HTTPException(status_code=403, detail="This meeting is not assigned to your account.")
    rows = db.scalars(select(MeetingRsvp).where(MeetingRsvp.meeting_id == meeting_id)).all()
    return {"data": [{"user_id": r.user_id, "status": r.status} for r in rows]}


__all__ = ["router"]
