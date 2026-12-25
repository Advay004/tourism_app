from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import active_record_ids, get_current_user, require_roles, user_has_any_role
from ..models import (
    Benefit,
    Event,
    GalleryItem,
    Notice,
    Property,
    User,
    UserRoleAssignment,
)
from ..schemas import EventCreateRequest, NoticeCreateRequest
from ..serializers import (
    benefit_to_dict,
    directory_user_to_dict,
    event_to_dict,
    gallery_to_dict,
    notice_to_dict,
    property_to_dict,
)

router = APIRouter(tags=["content"])

_ASSOCIATION_CONTENT_ROLES = (
    "president",
    "secretary",
    "executive_committee",
    "member",
)


@router.get("/notices")
def list_notices(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_ASSOCIATION_CONTENT_ROLES)),
) -> dict:
    rows = db.scalars(
        select(Notice).order_by(Notice.published_at.desc())
    ).all()
    return {"data": [notice_to_dict(row) for row in rows]}


@router.post("/notices", status_code=201)
def create_notice(
    payload: NoticeCreateRequest,
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("president", "secretary")),
) -> dict:
    category_label = payload.category_label.strip() or payload.category.title()
    notice = Notice(
        title=payload.title.strip(),
        message=payload.message.strip(),
        category=payload.category,
        category_label=category_label,
        attachment_name=payload.attachment_name.strip() if payload.attachment_name else None,
        attachment_url=payload.attachment_url.strip() if payload.attachment_url else None,
    )
    db.add(notice)
    db.commit()
    db.refresh(notice)
    return {"message": "Notice published.", "data": notice_to_dict(notice)}


@router.get("/events")
def list_events(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_ASSOCIATION_CONTENT_ROLES)),
) -> dict:
    rows = db.scalars(
        select(Event).order_by(Event.is_past.asc(), Event.created_at.desc())
    ).all()
    return {"data": [event_to_dict(row) for row in rows]}


@router.post("/events", status_code=201)
def create_event(
    payload: EventCreateRequest,
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("president", "secretary")),
) -> dict:
    event = Event(
        title=payload.title.strip(),
        date_label=payload.date.strip(),
        time_label=payload.time.strip(),
        venue=payload.venue.strip(),
        category=payload.category.strip(),
        seats_left=payload.seats_left,
        description=payload.description.strip(),
    )
    db.add(event)
    db.commit()
    db.refresh(event)
    return {"message": "Event created.", "data": event_to_dict(event)}


@router.get("/benefits")
def list_benefits(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_ASSOCIATION_CONTENT_ROLES)),
) -> dict:
    rows = db.scalars(
        select(Benefit)
        .where(Benefit.is_active.is_(True))
        .order_by(Benefit.category, Benefit.title)
    ).all()
    return {"data": [benefit_to_dict(row) for row in rows]}


@router.get("/gallery")
def list_gallery(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_ASSOCIATION_CONTENT_ROLES)),
) -> dict:
    rows = db.scalars(
        select(GalleryItem).order_by(
            GalleryItem.sort_order, GalleryItem.title
        )
    ).all()
    items = [gallery_to_dict(row) for row in rows]
    properties = db.scalars(
        select(Property).where(Property.approval_status == "approved")
    ).all()
    for prop in properties:
        for index, image_url in enumerate(property_to_dict(prop)["gallery"]):
            items.append(
                {
                    "id": f"{prop.id}-property-{index}",
                    "title": prop.name,
                    "category": "Property",
                    "image_url": image_url,
                }
            )
    return {"data": items}


_DIRECTORY_VIEW_ROLES = (
    "president",
    "secretary",
    "executive_committee",
    "member",
)
_DIRECTORY_LISTED_ROLES = (
    "president",
    "secretary",
    "executive_committee",
    "member",
)


@router.get("/directory")
def list_directory(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_DIRECTORY_VIEW_ROLES)),
) -> dict:
    member_user_ids = (
        select(UserRoleAssignment.user_id)
        .where(UserRoleAssignment.role.in_(_DIRECTORY_LISTED_ROLES))
        .distinct()
    )
    rows = db.scalars(
        select(User)
        .where(
            User.is_activated.is_(True),
            User.is_suspended.is_(False),
            or_(
                User.role.in_(_DIRECTORY_LISTED_ROLES),
                User.id.in_(member_user_ids),
            ),
        )
        .order_by(User.created_at, User.id)
    ).all()
    return {"data": [directory_user_to_dict(row) for row in rows]}


@router.get("/properties")
def list_properties(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    rows = db.scalars(
        select(Property)
        .where(or_(Property.user_id == user.id, Property.id == user.property_id))
        .order_by(Property.created_at.desc())
    ).all()
    return {"data": [property_to_dict(row) for row in rows]}


@router.get("/property")
def get_property(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    prop = db.scalars(
        select(Property)
        .where(or_(Property.user_id == user.id, Property.id == user.property_id))
        .order_by(Property.created_at.desc())
    ).first()
    if prop is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No property is linked to this account.",
        )
    return {"data": property_to_dict(prop)}


__all__ = ["router"]
