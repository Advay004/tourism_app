from __future__ import annotations

import json
from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user, require_roles
from ..models import (
    Event,
    EventRegistration,
    Property,
    PropertyRequestHistory,
    SupportTicket,
    User,
    utcnow,
)
from ..schemas import (
    EventRegistrationRequest,
    PropertyCreateRequest,
    SupportTicketRequest,
    SupportTicketStatusRequest,
)
from ..serializers import property_to_dict, ticket_to_dict

router = APIRouter(tags=["actions"])


@router.post("/events/{event_id}/registrations", status_code=201)
def register_for_event(
    event_id: str,
    payload: EventRegistrationRequest,
    db: Session = Depends(get_db),
    user: User = Depends(
        require_roles("president", "secretary", "executive_committee", "member")
    ),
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


@router.get("/support/tickets")
def list_support_tickets(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
) -> dict:
    is_manager = any(r in {"president", "secretary"} for r in user.roles)
    stmt = (
        select(SupportTicket, User)
        .join(User, User.id == SupportTicket.user_id)
        .order_by(SupportTicket.created_at.desc())
    )
    if not is_manager:
        stmt = stmt.where(SupportTicket.user_id == user.id)
    rows = db.execute(stmt).all()
    return {
        "data": [
            {
                **ticket_to_dict(ticket),
                "user_id": requester.id,
                "requester_name": requester.name,
                "requester_mobile": requester.mobile,
                "requester_email": requester.email,
            }
            for ticket, requester in rows
        ]
    }


@router.patch("/support/tickets/{ticket_id}/status")
def update_support_ticket_status(
    ticket_id: str,
    payload: SupportTicketStatusRequest,
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("president", "secretary")),
) -> dict:
    ticket = db.get(SupportTicket, ticket_id)
    if ticket is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Support ticket not found.",
        )
    ticket.status = payload.status
    db.commit()
    db.refresh(ticket)
    return {
        "message": "Ticket status updated.",
        "ticket": ticket_to_dict(ticket),
    }


@router.post("/support/tickets", status_code=201)
def create_support_ticket(
    payload: SupportTicketRequest,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("member", "applicant")),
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
    user: User = Depends(require_roles("member", "applicant", "president", "secretary")),
) -> dict:
    prop = Property(
        user_id=user.id,
        name=payload.name.strip(),
        category=payload.category.strip(),
        location=payload.location.strip(),
        district=payload.district.strip(),
        registration_no=payload.registration_no.strip(),
        room_count=payload.room_count,
        gallery=json.dumps(payload.gallery),
        approval_status="pending",
    )
    db.add(prop)
    db.flush()
    user.property_id = prop.id
    _replace_children(db, prop, payload)
    _record_pending_property_request(
        db,
        owner_id=user.id,
        prop=prop,
        request_type="addition",
        original_details={},
        requested_details=payload.model_dump(),
    )
    db.commit()
    db.refresh(prop)
    return {"message": "Property created.", "data": property_to_dict(prop)}


@router.get("/properties/requests")
def list_property_requests(
    db: Session = Depends(get_db),
    user: User = Depends(
        require_roles("member", "applicant", "president", "secretary")
    ),
) -> dict:
    rows = db.scalars(
        select(PropertyRequestHistory)
        .where(PropertyRequestHistory.owner_id == user.id)
        .order_by(PropertyRequestHistory.submitted_at.desc())
    ).all()
    return {
        "data": [
            {
                "id": row.id,
                "property_id": row.property_id,
                "request_type": row.request_type,
                "status": row.status,
                "original_details": _decode_property_json(row.original_details, {}),
                "requested_details": _decode_property_json(row.requested_details, {}),
                "reason": row.decision_reason,
                "submitted_at": row.submitted_at.isoformat(),
                "reviewed_at": row.reviewed_at.isoformat() if row.reviewed_at else None,
            }
            for row in rows
        ]
    }


@router.post("/properties/{property_id}")
def update_property_by_id(
    property_id: str,
    payload: PropertyCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("member", "applicant", "president", "secretary")),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None or not _is_property_owner(user, prop):
        raise HTTPException(status_code=404, detail="Property not found.")
    data = _property_payload_data(payload, prop)
    _submit_property_changes(db, prop, data, user.id)
    db.commit()
    db.refresh(prop)
    return {"message": "Property changes submitted for approval.", "data": property_to_dict(prop)}


@router.post("/property")
def update_property(
    payload: PropertyCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("member", "applicant", "president", "secretary")),
) -> dict:
    prop = db.scalars(
        select(Property)
        .where((Property.user_id == user.id) | (Property.id == user.property_id))
        .order_by(Property.created_at)
    ).first()
    if prop is None:
        prop = Property(
            user_id=user.id,
            name=payload.name.strip(),
            category=payload.category.strip(),
            location=payload.location.strip(),
            district=payload.district.strip(),
            registration_no=payload.registration_no.strip(),
            room_count=payload.room_count,
            gallery=json.dumps(payload.gallery),
            approval_status="pending",
        )
        db.add(prop)
        db.flush()
        user.property_id = prop.id
        _replace_children(db, prop, payload)
        _record_pending_property_request(
            db,
            owner_id=user.id,
            prop=prop,
            request_type="addition",
            original_details={},
            requested_details=payload.model_dump(),
        )
        db.commit()
        db.refresh(prop)
        return {"message": "Property submitted for approval.", "data": property_to_dict(prop)}
    if not _is_property_owner(user, prop):
        raise HTTPException(status_code=404, detail="Property not found.")
    _submit_property_changes(db, prop, _property_payload_data(payload, prop), user.id)
    db.commit()
    db.refresh(prop)
    return {"message": "Property changes submitted for approval.", "data": property_to_dict(prop)}


def _is_property_owner(user: User, prop: Property) -> bool:
    return prop.user_id == user.id or prop.id == user.property_id


def _property_payload_data(payload: PropertyCreateRequest, prop: Property) -> dict:
    data = payload.model_dump()
    try:
        pending = json.loads(prop.pending_changes or "{}")
    except (json.JSONDecodeError, TypeError):
        pending = {}
    base = pending if isinstance(pending, dict) and pending else _current_property_data(prop)
    if not data["gallery"]:
        data["gallery"] = base.get("gallery", [])
    for field in ("rooms", "amenities"):
        if not data[field]:
            data[field] = base.get(field, [])
    return data


def _current_property_data(prop: Property) -> dict:
    try:
        gallery = json.loads(prop.gallery or "[]")
    except (json.JSONDecodeError, TypeError):
        gallery = []
    return {
        "name": prop.name,
        "category": prop.category,
        "location": prop.location,
        "district": prop.district,
        "registration_no": prop.registration_no,
        "room_count": prop.room_count,
        "gallery": gallery,
        "rooms": [{"type": r.type, "count": r.count, "price": r.price} for r in prop.rooms],
        "amenities": [a.name for a in prop.amenities],
        "outlets": [{"name": o.name, "description": o.description} for o in prop.outlets if o.kind == "outlet"],
        "banquet_halls": [{"name": o.name, "description": o.description} for o in prop.outlets if o.kind == "banquet"],
    }


def _submit_property_changes(
    db: Session, prop: Property, data: dict, owner_id: str
) -> None:
    request_type = "update" if prop.approval_status == "approved" else "addition"
    original_details = _current_property_data(prop) if request_type == "update" else {}
    if prop.approval_status == "approved":
        try:
            pending = json.loads(prop.pending_changes or "{}")
        except (json.JSONDecodeError, TypeError):
            pending = {}
        if not isinstance(pending, dict) or not pending:
            pending = _current_property_data(prop)
        pending.update(data)
        prop.pending_changes = json.dumps(pending)
        prop.rejection_reason = ""
        _record_pending_property_request(
            db,
            owner_id=owner_id,
            prop=prop,
            request_type=request_type,
            original_details=original_details,
            requested_details=pending,
        )
        return

    _apply_property_data(db, prop, data)
    prop.approval_status = "pending"
    prop.rejection_reason = ""
    prop.pending_changes = "{}"
    _record_pending_property_request(
        db,
        owner_id=owner_id,
        prop=prop,
        request_type="addition",
        original_details={},
        requested_details=data,
    )


def _record_pending_property_request(
    db: Session,
    *,
    owner_id: str,
    prop: Property,
    request_type: str,
    original_details: dict,
    requested_details: dict,
) -> PropertyRequestHistory:
    existing = db.scalar(
        select(PropertyRequestHistory)
        .where(
            PropertyRequestHistory.property_id == prop.id,
            PropertyRequestHistory.owner_id == owner_id,
            PropertyRequestHistory.status == "pending",
        )
        .order_by(PropertyRequestHistory.submitted_at.desc())
    )
    if existing is not None:
        existing.request_type = request_type
        existing.requested_details = json.dumps(requested_details)
        return existing
    history = PropertyRequestHistory(
        property_id=prop.id,
        owner_id=owner_id,
        request_type=request_type,
        status="pending",
        original_details=json.dumps(original_details),
        requested_details=json.dumps(requested_details),
    )
    db.add(history)
    return history


def _sync_pending_property_request(db: Session, prop: Property, owner_id: str) -> None:
    request = db.scalar(
        select(PropertyRequestHistory)
        .where(
            PropertyRequestHistory.property_id == prop.id,
            PropertyRequestHistory.owner_id == owner_id,
            PropertyRequestHistory.status == "pending",
        )
        .order_by(PropertyRequestHistory.submitted_at.desc())
    )
    if prop.approval_status == "approved":
        requested = _decode_property_json(prop.pending_changes, {})
        if request is None and requested:
            request = _record_pending_property_request(
                db,
                owner_id=owner_id,
                prop=prop,
                request_type="update",
                original_details=_current_property_data(prop),
                requested_details=requested,
            )
        elif request is not None:
            request.requested_details = json.dumps(requested)
    else:
        requested = _current_property_data(prop)
        if request is None:
            request = _record_pending_property_request(
                db,
                owner_id=owner_id,
                prop=prop,
                request_type="addition",
                original_details={},
                requested_details=requested,
            )
        else:
            request.requested_details = json.dumps(requested)


def _decode_property_json(raw: str, fallback: dict) -> dict:
    try:
        value = json.loads(raw or "")
    except (json.JSONDecodeError, TypeError):
        return fallback
    return value if isinstance(value, dict) else fallback


def _apply_property_data(db: Session, prop: Property, data: dict) -> None:
    prop.name = str(data.get("name", prop.name)).strip()
    prop.category = str(data.get("category", "")).strip()
    prop.location = str(data.get("location", "")).strip()
    prop.district = str(data.get("district", "")).strip()
    prop.registration_no = str(data.get("registration_no", "")).strip()
    prop.room_count = int(data.get("room_count", 0))
    prop.gallery = json.dumps(data.get("gallery", []))
    for child in [*prop.rooms, *prop.amenities, *prop.outlets]:
        db.delete(child)
    db.flush()
    _replace_children(db, prop, PropertyCreateRequest(**data))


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


@router.delete("/properties/{property_id}")
def delete_property(
    property_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(
        require_roles("member", "applicant", "president", "secretary")
    ),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None or not _is_property_owner(user, prop):
        raise HTTPException(status_code=404, detail="Property not found.")

    image_urls: set[str] = set()
    try:
        gallery = json.loads(prop.gallery or "[]")
        if isinstance(gallery, list):
            image_urls.update(url for url in gallery if isinstance(url, str))
    except (json.JSONDecodeError, TypeError):
        pass
    try:
        pending = json.loads(prop.pending_changes or "{}")
        pending_gallery = pending.get("gallery", []) if isinstance(pending, dict) else []
        if isinstance(pending_gallery, list):
            image_urls.update(url for url in pending_gallery if isinstance(url, str))
    except (json.JSONDecodeError, TypeError):
        pass

    linked_users = db.scalars(select(User).where(User.property_id == prop.id)).all()
    for linked_user in linked_users:
        linked_user.property_id = None
    history_rows = db.scalars(
        select(PropertyRequestHistory).where(
            PropertyRequestHistory.property_id == prop.id
        )
    ).all()
    for history in history_rows:
        history.property_id = None
    db.delete(prop)
    db.commit()

    upload_root = UPLOAD_DIR.resolve()
    for image_url in image_urls:
        if not image_url.startswith("/uploads/"):
            continue
        filename = image_url.removeprefix("/uploads/")
        if not filename or Path(filename).name != filename:
            continue
        image_path = (upload_root / filename).resolve()
        if image_path.parent == upload_root:
            try:
                image_path.unlink(missing_ok=True)
            except OSError:
                # The property has been deleted; a stale file must not turn the
                # successful delete response into an API error.
                pass

    return {"message": "Property and associated gallery images deleted."}


@router.post("/properties/{property_id}/gallery")
def upload_gallery_image(
    property_id: str,
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("member", "applicant", "president", "secretary")),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None or not _is_property_owner(user, prop):
        raise HTTPException(status_code=404, detail="Property not found.")
    suffix = Path(file.filename or "").suffix or ".jpg"
    filename = f"{uuid.uuid4().hex}{suffix}"
    dest = UPLOAD_DIR / filename
    with dest.open("wb") as f:
        import shutil
        shutil.copyfileobj(file.file, f)
    url = f"/uploads/{filename}"
    if prop.approval_status == "approved":
        try:
            pending = json.loads(prop.pending_changes or "{}")
        except (json.JSONDecodeError, TypeError):
            pending = {}
        if not isinstance(pending, dict) or not pending:
            pending = _current_property_data(prop)
        pending.setdefault("gallery", []).append(url)
        prop.pending_changes = json.dumps(pending)
        prop.rejection_reason = ""
    else:
        try:
            gallery = json.loads(prop.gallery or "[]")
        except (json.JSONDecodeError, TypeError):
            gallery = []
        gallery.append(url)
        prop.gallery = json.dumps(gallery)
        prop.approval_status = "pending"
        prop.rejection_reason = ""
    _sync_pending_property_request(db, prop, user.id)
    db.commit()
    db.refresh(prop)
    return {"message": "Image uploaded.", "url": url, "data": property_to_dict(prop)}


@router.delete("/properties/{property_id}/gallery")
def remove_gallery_image(
    property_id: str,
    url: str,
    db: Session = Depends(get_db),
    user: User = Depends(require_roles("member", "applicant", "president", "secretary")),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None or not _is_property_owner(user, prop):
        raise HTTPException(status_code=404, detail="Property not found.")
    if prop.approval_status == "approved":
        try:
            pending = json.loads(prop.pending_changes or "{}")
        except (json.JSONDecodeError, TypeError):
            pending = {}
        if not isinstance(pending, dict) or not pending:
            pending = _current_property_data(prop)
        pending["gallery"] = [item for item in pending.get("gallery", []) if item != url]
        prop.pending_changes = json.dumps(pending)
        prop.rejection_reason = ""
    else:
        try:
            gallery = json.loads(prop.gallery or "[]")
        except (json.JSONDecodeError, TypeError):
            gallery = []
        prop.gallery = json.dumps([item for item in gallery if item != url])
        prop.approval_status = "pending"
        prop.rejection_reason = ""
    _sync_pending_property_request(db, prop, user.id)
    db.commit()
    db.refresh(prop)
    return {"message": "Image removed.", "data": property_to_dict(prop)}


__all__ = ["router"]
