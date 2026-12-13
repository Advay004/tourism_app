from __future__ import annotations

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from fastapi.staticfiles import StaticFiles
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user
from ..models import Event, EventRegistration, Property, SupportTicket, User
from ..schemas import (
    EventRegistrationRequest,
    PropertyCreateRequest,
    PropertyUpdateRequest,
    SupportTicketRequest,
)
from ..serializers import property_to_dict, ticket_to_dict

router = APIRouter(tags=["actions"])


@router.post("/events/{event_id}/registrations", status_code=201)
def register_for_event(
    event_id: str,
    payload: EventRegistrationRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    event = db.get(Event, event_id)
    if event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Event not found.",
        )

    if event.is_past:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="This event has already taken place.",
        )

    existing = db.scalar(
        select(EventRegistration).where(
            EventRegistration.event_id == event_id,
            EventRegistration.user_id == user.id,
        )
    )
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="You have already registered for this event.",
        )

    if 0 <= event.seats_left < payload.delegates:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Not enough seats are left for this event.",
        )

    registration = EventRegistration(
        event_id=event_id,
        user_id=user.id,
        delegates=payload.delegates,
    )
    db.add(registration)

    if event.seats_left >= 0:
        event.seats_left -= payload.delegates

    db.commit()
    db.refresh(registration)

    return {
        "message": "Registration confirmed.",
        "registration": {
            "id": registration.id,
            "event_id": registration.event_id,
            "delegates": registration.delegates,
        },
    }


@router.post("/support/tickets", status_code=201)
def create_support_ticket(
    payload: SupportTicketRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    ticket = SupportTicket(
        user_id=user.id,
        category=payload.category.strip(),
        subject=payload.subject.strip(),
        message=payload.message.strip(),
    )
    db.add(ticket)
    db.commit()
    db.refresh(ticket)

    return {
        "message": "Your request has been submitted.",
        "ticket": ticket_to_dict(ticket),
    }


@router.post("/properties", status_code=201)
def create_property(
    payload: PropertyCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    prop = Property(
        user_id=user.id,
        name=payload.name.strip(),
        category=payload.category.strip(),
        location=payload.location.strip(),
        district=payload.district.strip(),
        registration_no=payload.registration_no.strip(),
        room_count=payload.room_count,
        gallery=__import__("json").dumps(payload.gallery),
    )
    db.add(prop)
    db.flush()
    user.property_id = prop.id
    _replace_children(db, prop, payload)
    db.commit()
    db.refresh(prop)
    return {"message": "Property created.", "data": property_to_dict(prop)}


@router.post("/properties/{property_id}")
def update_property_by_id(
    property_id: str,
    payload: PropertyCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None or (prop.user_id is not None and prop.user_id != user.id):
        raise HTTPException(status_code=404, detail="Property not found.")
    prop.name = payload.name.strip()
    prop.category = payload.category.strip()
    prop.location = payload.location.strip()
    prop.district = payload.district.strip()
    prop.registration_no = payload.registration_no.strip()
    prop.room_count = payload.room_count
    prop.gallery = __import__("json").dumps(payload.gallery)
    # replace children
    for room in list(prop.rooms):
        db.delete(room)
    for amenity in list(prop.amenities):
        db.delete(amenity)
    for outlet in list(prop.outlets):
        db.delete(outlet)
    db.flush()
    _replace_children(db, prop, payload)
    db.commit()
    db.refresh(prop)
    return {"message": "Property updated.", "data": property_to_dict(prop)}


@router.post("/property")
def update_property(
    payload: PropertyCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    # backward-compatible: update first property or create
    prop = db.scalars(select(Property).where(Property.user_id == user.id).order_by(Property.created_at)).first()
    if prop is None:
        prop = Property(
            user_id=user.id,
            name=payload.name.strip(),
            category=payload.category.strip(),
            location=payload.location.strip(),
            district=payload.district.strip(),
            registration_no=payload.registration_no.strip(),
            room_count=payload.room_count,
            gallery=__import__("json").dumps(payload.gallery),
        )
        db.add(prop)
        db.flush()
        user.property_id = prop.id
        _replace_children(db, prop, payload)
        db.commit()
        db.refresh(prop)
        return {"message": "Property created.", "data": property_to_dict(prop)}
    prop.name = payload.name.strip()
    prop.category = payload.category.strip()
    prop.location = payload.location.strip()
    prop.district = payload.district.strip()
    prop.registration_no = payload.registration_no.strip()
    prop.room_count = payload.room_count
    prop.gallery = __import__("json").dumps(payload.gallery)
    for room in list(prop.rooms):
        db.delete(room)
    for amenity in list(prop.amenities):
        db.delete(amenity)
    for outlet in list(prop.outlets):
        db.delete(outlet)
    db.flush()
    _replace_children(db, prop, payload)
    db.commit()
    db.refresh(prop)
    return {"message": "Property updated.", "data": property_to_dict(prop)}


@router.delete("/properties/{property_id}", status_code=204)
def delete_property(
    property_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> None:
    prop = db.get(Property, property_id)
    if prop is None or (prop.user_id is not None and prop.user_id != user.id):
        raise HTTPException(status_code=404, detail="Property not found.")
    db.delete(prop)
    db.commit()


def _replace_children(db, prop, payload):
    from ..models import PropertyAmenity, PropertyOutlet, PropertyRoom
    for r in payload.rooms:
        db.add(PropertyRoom(property_id=prop.id, type=str(r.get("type","")), count=str(r.get("count","")), price=str(r.get("price",""))))
    for a in payload.amenities:
        db.add(PropertyAmenity(property_id=prop.id, name=str(a)))
    for o in payload.outlets:
        db.add(PropertyOutlet(property_id=prop.id, kind="outlet", name=str(o.get("name","")), description=str(o.get("description",""))))
    for b in payload.banquet_halls:
        db.add(PropertyOutlet(property_id=prop.id, kind="banquet", name=str(b.get("name","")), description=str(b.get("description",""))))


import os
import uuid
from pathlib import Path

UPLOAD_DIR = Path("/tmp/cherai_uploads")
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)


@router.post("/properties/{property_id}/gallery")
def upload_gallery_image(
    property_id: str,
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None or (prop.user_id is not None and prop.user_id != user.id):
        raise HTTPException(status_code=404, detail="Property not found.")
    suffix = Path(file.filename or "").suffix or ".jpg"
    filename = f"{uuid.uuid4().hex}{suffix}"
    dest = UPLOAD_DIR / filename
    with dest.open("wb") as f:
        import shutil
        shutil.copyfileobj(file.file, f)
    url = f"/uploads/{filename}"
    gallery = []
    try:
        import json
        gallery = json.loads(prop.gallery or "[]")
    except Exception:
        gallery = []
    gallery.append(url)
    prop.gallery = __import__("json").dumps(gallery)
    db.commit()
    db.refresh(prop)
    return {"message": "Image uploaded.", "url": url, "data": property_to_dict(prop)}


@router.delete("/properties/{property_id}/gallery")
def remove_gallery_image(
    property_id: str,
    url: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None or (prop.user_id is not None and prop.user_id != user.id):
        raise HTTPException(status_code=404, detail="Property not found.")
    try:
        import json
        gallery = json.loads(prop.gallery or "[]")
    except Exception:
        gallery = []
    gallery = [u for u in gallery if u != url]
    prop.gallery = __import__("json").dumps(gallery)
    db.commit()
    db.refresh(prop)
    return {"message": "Image removed.", "data": property_to_dict(prop)}


__all__ = ["router"]
