from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user
from ..models import (
    Benefit,
    Document,
    Event,
    GalleryItem,
    Notice,
    Property,
    User,
)
from ..serializers import (
    benefit_to_dict,
    directory_user_to_dict,
    document_to_dict,
    event_to_dict,
    gallery_to_dict,
    notice_to_dict,
    property_to_dict,
)

router = APIRouter(tags=["content"])


@router.get("/notices")
def list_notices(
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> dict:
    rows = db.scalars(
        select(Notice).order_by(Notice.published_at.desc())
    ).all()
    return {"data": [notice_to_dict(row) for row in rows]}


@router.get("/events")
def list_events(
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> dict:
    rows = db.scalars(
        select(Event).order_by(Event.is_past.asc(), Event.created_at.desc())
    ).all()
    return {"data": [event_to_dict(row) for row in rows]}


@router.get("/documents")
def list_documents(
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> dict:
    rows = db.scalars(
        select(Document).order_by(Document.created_at.desc())
    ).all()
    return {"data": [document_to_dict(row) for row in rows]}


@router.get("/benefits")
def list_benefits(
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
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
    _: User = Depends(get_current_user),
) -> dict:
    rows = db.scalars(
        select(GalleryItem).order_by(
            GalleryItem.sort_order, GalleryItem.title
        )
    ).all()
    return {"data": [gallery_to_dict(row) for row in rows]}


@router.get("/directory")
def list_directory(
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> dict:
    rows = db.scalars(
        select(User)
        .where(User.is_activated.is_(True))
        .order_by(User.created_at, User.id)
    ).all()
    return {"data": [directory_user_to_dict(row) for row in rows]}


@router.get("/properties")
def list_properties(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    rows = db.scalars(
        select(Property).where(
            (Property.user_id == user.id) | (Property.id == user.property_id)
        ).order_by(Property.created_at)
    ).all()
    return {"data": [property_to_dict(row) for row in rows]}


@router.get("/property")
def get_property(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    prop = user.property
    if prop is None:
        prop = db.scalars(
            select(Property).where(Property.user_id == user.id).order_by(Property.created_at)
        ).first()
    if prop is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No property is linked to this account.",
        )
    return {"data": property_to_dict(prop)}


__all__ = ["router"]
