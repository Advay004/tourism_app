from __future__ import annotations

import json

def _parse_json_list(value: str | None) -> list[str]:
    if not value:
        return []
    try:
        data = json.loads(value)
        if isinstance(data, list):
            return [str(x) for x in data]
    except (json.JSONDecodeError, TypeError):
        pass
    return []

from .models import (
    Benefit,
    Event,
    GalleryItem,
    Notice,
    Property,
    SupportTicket,
    User,
)

ROLE_LABELS = {
    "president": "President",
    "secretary": "Secretary",
    "executive_committee": "Executive Committee Member",
    "member": "Member",
    "applicant": "Applicant",
    "system_admin": "System Administrator",
    "auditor": "Auditor / Read-only Reviewer",
}


def _primary_role(user: User) -> str:
    roles = user.roles
    return roles[0] if roles else user.role


def user_to_dict(user: User) -> dict:
    prop = user.property_ref
    roles = user.roles
    primary = roles[0] if roles else user.role
    return {
        "id": user.id,
        "name": user.name,
        "role": primary,
        "role_label": ROLE_LABELS.get(primary, primary),
        "roles": roles,
        "role_labels": [ROLE_LABELS.get(r, r) for r in roles],
        "mobile": user.mobile,
        "email": user.email,
        "member_id": user.member_id,
        "property_name": prop.name if prop else "",
        "property_category": prop.category if prop else "",
        "room_count": prop.room_count if prop else 0,
        "membership_status": user.membership_status,
        "avatar_url": user.avatar_url,
        "is_activated": user.is_activated,
        "is_suspended": user.is_suspended,
    }


def technical_user_to_dict(user: User) -> dict:
    roles = user.roles
    primary = roles[0] if roles else user.role
    return {
        "id": user.id,
        "name": user.name,
        "mobile": user.mobile,
        "email": user.email,
        "member_id": user.member_id,
        "role": primary,
        "roles": roles,
        "is_activated": user.is_activated,
        "is_suspended": user.is_suspended,
        "suspended_at": user.suspended_at.isoformat() if user.suspended_at else None,
        "suspended_by": user.suspended_by,
        "suspension_reason": user.suspension_reason,
    }


def property_to_dict(prop: Property) -> dict:
    try:
        pending = json.loads(prop.pending_changes or "{}")
    except (json.JSONDecodeError, TypeError):
        pending = {}
    pending_gallery = pending.get("gallery", []) if isinstance(pending, dict) else []
    return {
        "id": prop.id,
        "name": prop.name,
        "category": prop.category,
        "location": prop.location,
        "district": prop.district,
        "registration_no": prop.registration_no,
        "room_count": prop.room_count,
        "approval_status": prop.approval_status,
        "has_pending_changes": isinstance(pending, dict) and bool(pending),
        "rejection_reason": prop.rejection_reason,
        "gallery": _parse_json_list(prop.gallery),
        "pending_gallery": pending_gallery if isinstance(pending_gallery, list) else [],
        "rooms": [
            {"type": room.type, "count": room.count, "price": room.price}
            for room in prop.rooms
        ],
        "amenities": [amenity.name for amenity in prop.amenities],
        "outlets": [
            {"name": outlet.name, "description": outlet.description}
            for outlet in prop.outlets
            if outlet.kind == "outlet"
        ],
        "banquet_halls": [
            {"name": outlet.name, "description": outlet.description}
            for outlet in prop.outlets
            if outlet.kind == "banquet"
        ],
        "staff": [
            {"name": staff.name, "role": staff.role, "status": staff.status}
            for staff in prop.staff
        ],
    }


def notice_to_dict(notice: Notice) -> dict:
    published = notice.published_at
    return {
        "id": notice.id,
        "title": notice.title,
        "message": notice.message,
        "category": notice.category,
        "category_label": notice.category_label,
        "timestamp": published.isoformat() if published else None,
        "published_at": published.isoformat() if published else None,
        "attachment_name": notice.attachment_name,
        "attachment_url": notice.attachment_url,
        "is_read": False,
    }


def event_to_dict(event: Event) -> dict:
    if event.is_past:
        seats_label = ""
    elif event.seats_left < 0:
        seats_label = "Open Access"
    else:
        seats_label = f"{event.seats_left} Seats Left"

    return {
        "id": event.id,
        "title": event.title,
        "date": event.date_label,
        "time": event.time_label,
        "location": event.venue,
        "venue": event.venue,
        "category": event.category,
        "seats": seats_label,
        "seats_left": event.seats_left,
        "description": event.description,
        "is_past": event.is_past,
        "attendees": event.attendees,
        "minutes_url": event.minutes_url,
    }


def benefit_to_dict(benefit: Benefit) -> dict:
    return {
        "id": benefit.id,
        "category": benefit.category,
        "title": benefit.title,
        "partner": benefit.partner,
        "description": benefit.description,
        "code": benefit.code,
    }


def gallery_to_dict(item: GalleryItem) -> dict:
    return {
        "id": item.id,
        "title": item.title,
        "category": item.category,
        "image_url": item.image_url,
    }


def directory_user_to_dict(user: User) -> dict:
    prop = user.property_ref
    if prop is not None and prop.approval_status != "approved":
        prop = None
    primary = _primary_role(user)
    return {
        "id": user.id,
        "name": user.name,
        "role": ROLE_LABELS.get(primary, primary),
        "role_key": primary,
        "property_name": prop.name if prop else "",
        "mobile": user.mobile if primary in {"president", "secretary"} else "",
    }


def ticket_to_dict(ticket: SupportTicket) -> dict:
    return {
        "id": ticket.id,
        "category": ticket.category,
        "subject": ticket.subject,
        "message": ticket.message,
        "status": ticket.status,
        "created_at": ticket.created_at.isoformat()
        if ticket.created_at
        else None,
    }


__all__ = [
    "ROLE_LABELS",
    "benefit_to_dict",
    "directory_user_to_dict",
    "event_to_dict",
    "gallery_to_dict",
    "notice_to_dict",
    "property_to_dict",
    "technical_user_to_dict",
    "ticket_to_dict",
    "user_to_dict",
]
