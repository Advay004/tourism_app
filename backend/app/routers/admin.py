from __future__ import annotations

import json
from datetime import UTC

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import and_, func, or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import active_record_ids, require_roles, user_has_any_role
from ..models import (
    AuditLog,
    ByeLaw,
    Meeting,
    MembershipApplication,
    PropertyAmenity,
    PropertyOutlet,
    PropertyRequestHistory,
    PropertyRoom,
    ROLE_PRIORITY,
    RecordAccessGrant,
    SafetyIncident,
    VALID_ROLES,
    AuthSession,
    Property,
    User,
    UserRoleAssignment,
    utcnow,
)
from ..schemas import (
    AccountReactivateRequest,
    AccountSuspendRequest,
    AdminMemberCreateRequest,
    AdminMemberUpdateRequest,
    PropertyReviewRequest,
    RoleAssignRequest,
    RecordAccessGrantRequest,
)
from ..serializers import property_to_dict, technical_user_to_dict, user_to_dict
from .audit import record_audit

router = APIRouter(prefix="/admin", tags=["admin"])

_MEMBER_VIEW_ROLES = ("president", "secretary")
_MEMBER_MANAGE_ROLES = ("president", "secretary")
_TECH_ADMIN_ROLES = ("system_admin",)
_RECORD_TARGET_MODELS = {
    "application": MembershipApplication,
    "audit_log": AuditLog,
    "incident": SafetyIncident,
    "meeting": Meeting,
    "member": User,
    "property": Property,
}
_EC_RECORD_TYPES = {"application", "incident", "meeting"}
_AUDITOR_RECORD_TYPES = set(_RECORD_TARGET_MODELS)


def _find_property(db: Session, name: str) -> Property | None:
    normalized = name.strip()
    if not normalized:
        return None
    return db.scalar(select(Property).where(Property.name == normalized))


def _get_or_create_property(db: Session, name: str) -> Property | None:
    normalized = name.strip()
    if not normalized:
        return None
    prop = _find_property(db, normalized)
    if prop is not None:
        return prop
    prop = Property(name=normalized)
    db.add(prop)
    db.flush()
    return prop


def _sync_primary_role(user: User) -> None:
    assigned = {ra.role for ra in user.role_assignments}
    for role in ROLE_PRIORITY:
        if role in assigned:
            user.role = role
            return
    if assigned:
        user.role = sorted(assigned)[0]
    else:
        user.role = ""


def _active_system_admin_count(db: Session) -> int:
    return (
        db.scalar(
            select(func.count(func.distinct(UserRoleAssignment.user_id)))
            .join(User, User.id == UserRoleAssignment.user_id)
            .where(
                UserRoleAssignment.role == "system_admin",
                User.is_suspended.is_(False),
                User.is_activated.is_(True),
            )
        )
        or 0
    )


def _revoke_all_sessions(db: Session, user_id: str) -> int:
    now = utcnow()
    sessions = db.scalars(
        select(AuthSession).where(
            AuthSession.user_id == user_id,
            AuthSession.revoked_at.is_(None),
        )
    ).all()
    for session in sessions:
        session.revoked_at = now
    return len(sessions)


def _revoke_record_access_grants(db: Session, user_id: str, actor_id: str) -> int:
    grants = db.scalars(
        select(RecordAccessGrant).where(
            RecordAccessGrant.user_id == user_id,
            RecordAccessGrant.revoked_at.is_(None),
        )
    ).all()
    now = utcnow()
    for grant in grants:
        grant.revoked_at = now
        grant.revoked_by = actor_id
    return len(grants)


# ---------------------------------------------------------------------------
# Association Member Records (Secretary manages; President views)
# ---------------------------------------------------------------------------


@router.get("/members")
def list_members(
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles(*_MEMBER_VIEW_ROLES, "auditor")),
) -> dict:
    query = select(User)
    if "auditor" in actor.roles and not set(_MEMBER_VIEW_ROLES) & set(actor.roles):
        query = query.where(User.id.in_(active_record_ids(db, actor, "member")))
    rows = db.scalars(query.order_by(User.created_at, User.id)).all()
    return {"data": [user_to_dict(row) for row in rows]}


@router.get("/properties")
def list_properties(
    search: str = "",
    user_id: str | None = None,
    category: str | None = None,
    district: str | None = None,
    approval_status: str | None = None,
    min_rooms: int | None = None,
    max_rooms: int | None = None,
    sort_by: str = "created_at",
    sort_order: str = "desc",
    offset: int = 0,
    limit: int = 100,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles(*_MEMBER_VIEW_ROLES, "auditor")),
) -> dict:
    owner_join = or_(
        User.id == Property.user_id,
        and_(Property.user_id.is_(None), User.property_id == Property.id),
    )
    query = select(Property, User).outerjoin(User, owner_join)
    if "auditor" in actor.roles and not set(_MEMBER_VIEW_ROLES) & set(actor.roles):
        query = query.where(Property.id.in_(active_record_ids(db, actor, "property")))
    if user_id:
        query = query.where(or_(Property.user_id == user_id, User.id == user_id))
    if category:
        query = query.where(Property.category.ilike(f"%{category.strip()}%"))
    if district:
        query = query.where(Property.district.ilike(f"%{district.strip()}%"))
    if approval_status == "needs_review":
        query = query.where(
            or_(
                Property.approval_status == "pending",
                Property.pending_changes != "{}",
            )
        )
    elif approval_status == "changes_pending":
        query = query.where(Property.pending_changes != "{}")
    elif approval_status:
        query = query.where(Property.approval_status == approval_status)
    if min_rooms is not None:
        query = query.where(Property.room_count >= min_rooms)
    if max_rooms is not None:
        query = query.where(Property.room_count <= max_rooms)
    if search.strip():
        needle = f"%{search.strip()}%"
        query = query.where(
            or_(
                Property.name.ilike(needle),
                Property.category.ilike(needle),
                Property.location.ilike(needle),
                Property.district.ilike(needle),
                Property.registration_no.ilike(needle),
                User.name.ilike(needle),
                User.mobile.ilike(needle),
                User.email.ilike(needle),
            )
        )
    sort_fields = {
        "name": Property.name,
        "category": Property.category,
        "district": Property.district,
        "room_count": Property.room_count,
        "created_at": Property.created_at,
        "owner": User.name,
    }
    sort_column = sort_fields.get(sort_by, Property.created_at)
    query = query.order_by(
        sort_column.asc() if sort_order.lower() == "asc" else sort_column.desc()
    )
    rows = db.execute(query.offset(max(0, offset)).limit(max(1, min(limit, 100)))).all()
    return {
        "data": [_admin_property_dict(prop, owner) for prop, owner in rows]
    }


@router.get("/properties/{property_id}")
def get_managed_property(
    property_id: str,
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_MEMBER_VIEW_ROLES)),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None:
        raise HTTPException(status_code=404, detail="Property not found.")
    owner = db.scalar(
        select(User).where(
            or_(User.id == prop.user_id, User.property_id == prop.id)
        ).order_by(User.created_at)
    )
    return {"data": _admin_property_dict(prop, owner)}


@router.post("/properties/{property_id}/approve")
def approve_property(
    property_id: str,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles(*_MEMBER_MANAGE_ROLES)),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None:
        raise HTTPException(status_code=404, detail="Property not found.")
    try:
        pending = json.loads(prop.pending_changes or "{}")
    except (json.JSONDecodeError, TypeError):
        pending = {}
    request = _pending_property_request(db, prop)
    if request is None:
        request = _legacy_pending_property_request(db, prop, pending)
    if isinstance(pending, dict) and pending:
        _apply_managed_property_changes(db, prop, pending)
    prop.approval_status = "approved"
    prop.pending_changes = "{}"
    prop.rejection_reason = ""
    if request is not None:
        request.status = "approved"
        request.reviewed_at = utcnow()
        request.reviewed_by = actor.id
        request.decision_reason = ""
    record_audit(
        db,
        actor_id=actor.id,
        action="property_approved",
        target_type="property",
        target_id=prop.id,
    )
    db.commit()
    db.refresh(prop)
    return {"message": "Property approved.", "data": property_to_dict(prop)}


@router.post("/properties/{property_id}/reject")
def reject_property(
    property_id: str,
    payload: PropertyReviewRequest,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles(*_MEMBER_MANAGE_ROLES)),
) -> dict:
    prop = db.get(Property, property_id)
    if prop is None:
        raise HTTPException(status_code=404, detail="Property not found.")
    try:
        pending = json.loads(prop.pending_changes or "{}")
    except (json.JSONDecodeError, TypeError):
        pending = {}
    request = _pending_property_request(db, prop)
    if request is None:
        request = _legacy_pending_property_request(db, prop, pending)
    if prop.approval_status != "approved":
        prop.approval_status = "rejected"
    prop.pending_changes = "{}"
    prop.rejection_reason = payload.reason.strip()
    if request is not None:
        request.status = "rejected"
        request.reviewed_at = utcnow()
        request.reviewed_by = actor.id
        request.decision_reason = prop.rejection_reason
    record_audit(
        db,
        actor_id=actor.id,
        action="property_rejected",
        target_type="property",
        target_id=prop.id,
        details=prop.rejection_reason,
    )
    db.commit()
    db.refresh(prop)
    return {"message": "Property submission rejected.", "data": property_to_dict(prop)}


def _pending_property_request(db: Session, prop: Property) -> PropertyRequestHistory | None:
    return db.scalar(
        select(PropertyRequestHistory)
        .where(
            PropertyRequestHistory.property_id == prop.id,
            PropertyRequestHistory.status == "pending",
        )
        .order_by(PropertyRequestHistory.submitted_at.desc())
    )


def _legacy_pending_property_request(
    db: Session, prop: Property, pending: object
) -> PropertyRequestHistory | None:
    owner_id = prop.user_id or db.scalar(
        select(User.id).where(User.property_id == prop.id).limit(1)
    )
    request_type = "update" if prop.approval_status == "approved" else "addition"
    try:
        requested = json.dumps(pending if isinstance(pending, dict) and pending else property_to_dict(prop))
    except (TypeError, ValueError):
        requested = "{}"
    if not owner_id:
        return None
    request = PropertyRequestHistory(
        property_id=prop.id,
        owner_id=owner_id,
        request_type=request_type,
        status="pending",
        original_details="{}" if request_type == "addition" else json.dumps(property_to_dict(prop)),
        requested_details=requested,
    )
    db.add(request)
    db.flush()
    return request


def _admin_property_dict(prop: Property, owner: User | None) -> dict:
    try:
        pending = json.loads(prop.pending_changes or "{}")
    except (json.JSONDecodeError, TypeError):
        pending = {}
    data = property_to_dict(prop)
    data.update(
        {
            "owner": {
                "id": owner.id,
                "name": owner.name,
                "phone": owner.mobile,
                "email": owner.email,
            }
            if owner
            else None,
            "pending_changes": pending,
            "created_at": prop.created_at.isoformat() if prop.created_at else None,
        }
    )
    return data


def _apply_managed_property_changes(db: Session, prop: Property, data: dict) -> None:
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
    prop.rooms = [PropertyRoom(type=str(row.get("type", "")), count=str(row.get("count", "")), price=str(row.get("price", ""))) for row in data.get("rooms", [])]
    prop.amenities = [PropertyAmenity(name=str(name)) for name in data.get("amenities", [])]
    prop.outlets = [
        PropertyOutlet(kind=kind, name=str(row.get("name", "")), description=str(row.get("description", "")))
        for kind, rows in (("outlet", data.get("outlets", [])), ("banquet", data.get("banquet_halls", [])))
        for row in rows
    ]


@router.post("/members", status_code=201)
def create_member(
    payload: AdminMemberCreateRequest,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles(*_MEMBER_MANAGE_ROLES)),
) -> dict:
    if db.scalar(select(User).where(User.mobile == payload.mobile)) is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A member with this mobile number already exists.",
        )
    if (
        db.scalar(select(User).where(User.member_id == payload.member_id))
        is not None
    ):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A member with this membership number already exists.",
        )

    initial_role = "member"
    if payload.role is not None and payload.role != "member":
        if not user_has_any_role(actor, "president"):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only the President can assign member roles.",
            )
        initial_role = payload.role

    user = User(
        name=payload.name.strip(),
        mobile=payload.mobile,
        email=payload.email.strip(),
        member_id=payload.member_id.strip(),
        role=initial_role,
        property_id=None,
        membership_status="Active",
        valid_till="",
        is_activated=True,
        password_hash=None,
    )
    db.add(user)
    db.flush()
    db.add(
        UserRoleAssignment(
            user_id=user.id,
            role=initial_role,
            assigned_by=actor.id,
        )
    )
    record_audit(
        db,
        actor_id=actor.id,
        action="member_record_created",
        target_type="user",
        target_id=user.id,
        details=json.dumps({"role": initial_role, "member_id": user.member_id}),
    )
    db.commit()
    db.refresh(user)

    return {
        "message": (
            "Member created and marked active. They can use account activation "
            "to set their first password."
        ),
        "data": user_to_dict(user),
    }


@router.patch("/members/{user_id}")
def update_member(
    user_id: str,
    payload: AdminMemberUpdateRequest,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles(*_MEMBER_MANAGE_ROLES)),
) -> dict:
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Member not found."
        )

    changes: dict[str, dict[str, str | None]] = {}

    if payload.mobile is not None and payload.mobile != user.mobile:
        if (
            db.scalar(
                select(User).where(
                    User.mobile == payload.mobile, User.id != user_id
                )
            )
            is not None
        ):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="A member with this mobile number already exists.",
            )
        changes["mobile"] = {"old": user.mobile, "new": payload.mobile}
        user.mobile = payload.mobile

    if payload.member_id is not None and payload.member_id != user.member_id:
        new_member_id = payload.member_id.strip()
        if (
            db.scalar(
                select(User).where(
                    User.member_id == new_member_id, User.id != user_id
                )
            )
            is not None
        ):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="A member with this membership number already exists.",
            )
        changes["member_id"] = {"old": user.member_id, "new": new_member_id}
        user.member_id = new_member_id

    if payload.name is not None:
        new_name = payload.name.strip()
        if new_name != user.name:
            changes["name"] = {"old": user.name, "new": new_name}
            user.name = new_name
    if payload.email is not None:
        new_email = payload.email.strip()
        if new_email != user.email:
            changes["email"] = {"old": user.email, "new": new_email}
            user.email = new_email
    if payload.membership_status is not None:
        new_status = payload.membership_status.strip()
        if new_status != user.membership_status:
            changes["membership_status"] = {
                "old": user.membership_status,
                "new": new_status,
            }
            user.membership_status = new_status
    if payload.property_name is not None:
        prop = _get_or_create_property(db, payload.property_name)
        new_prop_id = prop.id if prop else None
        if new_prop_id != user.property_id:
            changes["property_id"] = {
                "old": user.property_id,
                "new": new_prop_id,
            }
            user.property_id = new_prop_id
    if payload.role is not None and payload.role != user.role:
        if not user_has_any_role(actor, "president"):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only the President can change member roles.",
            )
        old_role = user.role
        existing_assignments = db.scalars(
            select(UserRoleAssignment).where(
                UserRoleAssignment.user_id == user.id
            )
        ).all()
        for assignment in existing_assignments:
            db.delete(assignment)
        db.flush()
        db.add(
            UserRoleAssignment(
                user_id=user.id,
                role=payload.role,
                assigned_by=actor.id,
            )
        )
        user.role = payload.role
        changes["role"] = {"old": old_role, "new": payload.role}
        _revoke_all_sessions(db, user.id)

    if changes:
        record_audit(
            db,
            actor_id=actor.id,
            action="member_record_updated",
            target_type="user",
            target_id=user.id,
            details=json.dumps(changes),
        )

    db.commit()
    db.refresh(user)
    return {"message": "Member updated.", "data": user_to_dict(user)}


# ---------------------------------------------------------------------------
# Association Role Changes and Technical Account Administration
# ---------------------------------------------------------------------------


@router.get("/users")
def list_technical_users(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_TECH_ADMIN_ROLES)),
) -> dict:
    rows = db.scalars(select(User).order_by(User.created_at, User.id)).all()
    return {"data": [technical_user_to_dict(row) for row in rows]}


@router.post("/users/{user_id}/roles", status_code=201)
def assign_role(
    user_id: str,
    payload: RoleAssignRequest,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles("president", "secretary", *_TECH_ADMIN_ROLES)),
) -> dict:
    if payload.role == "system_admin":
        if not user_has_any_role(actor, "system_admin"):
            raise HTTPException(status_code=403, detail="System administrator role required.")
    elif not user_has_any_role(actor, "president", "secretary"):
        raise HTTPException(status_code=403, detail="President role required for association roles.")

    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )

    existing = db.scalar(
        select(UserRoleAssignment).where(
            UserRoleAssignment.user_id == user_id,
            UserRoleAssignment.role == payload.role,
        )
    )
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"User already has the '{payload.role}' role.",
        )

    previous_roles = user.roles
    assignment = UserRoleAssignment(
        user_id=user_id,
        role=payload.role,
        assigned_by=actor.id,
    )
    db.add(assignment)
    db.flush()
    db.refresh(user)
    _sync_primary_role(user)
    _revoke_all_sessions(db, user.id)

    record_audit(
        db,
        actor_id=actor.id,
        action="role_assigned",
        target_type="user",
        target_id=user.id,
        details=json.dumps(
            {
                "role": payload.role,
                "previous_roles": previous_roles,
                "new_roles": user.roles,
                "remarks": payload.remarks.strip(),
            }
        ),
    )
    db.commit()
    db.refresh(user)
    return {
        "message": f"Role '{payload.role}' assigned.",
        "data": technical_user_to_dict(user),
    }


@router.delete("/users/{user_id}/roles/{role}")
def remove_role(
    user_id: str,
    role: str,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles("president", "secretary", *_TECH_ADMIN_ROLES)),
) -> dict:
    if role not in VALID_ROLES:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Unknown role.",
        )

    if role == "system_admin":
        if not user_has_any_role(actor, "system_admin"):
            raise HTTPException(status_code=403, detail="System administrator role required.")
    elif not user_has_any_role(actor, "president", "secretary"):
        raise HTTPException(status_code=403, detail="President role required for association roles.")

    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )

    assignment = db.scalar(
        select(UserRoleAssignment).where(
            UserRoleAssignment.user_id == user_id,
            UserRoleAssignment.role == role,
        )
    )
    if assignment is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"User does not have the '{role}' role.",
        )

    if (
        role == "system_admin"
        and not user.is_suspended
        and user.is_activated
        and _active_system_admin_count(db) <= 1
    ):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cannot remove the last active system_admin role.",
        )

    previous_roles = user.roles
    db.delete(assignment)
    db.flush()
    db.refresh(user)
    _sync_primary_role(user)
    _revoke_all_sessions(db, user.id)

    record_audit(
        db,
        actor_id=actor.id,
        action="role_removed",
        target_type="user",
        target_id=user.id,
        details=json.dumps(
            {
                "role": role,
                "previous_roles": previous_roles,
                "new_roles": user.roles,
            }
        ),
    )
    db.commit()
    db.refresh(user)
    return {
        "message": f"Role '{role}' removed.",
        "data": technical_user_to_dict(user),
    }


@router.post("/users/{user_id}/suspend")
def suspend_user(
    user_id: str,
    payload: AccountSuspendRequest,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles(*_TECH_ADMIN_ROLES)),
) -> dict:
    if actor.id == user_id:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="You cannot suspend your own account.",
        )

    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )

    if user.is_suspended:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Account is already suspended.",
        )

    if (
        "system_admin" in user.roles
        and user.is_activated
        and _active_system_admin_count(db) <= 1
    ):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cannot suspend the last active system_admin account.",
        )

    user.is_suspended = True
    user.suspended_at = utcnow()
    user.suspended_by = actor.id
    user.suspension_reason = payload.reason.strip()
    revoked_sessions = _revoke_all_sessions(db, user.id)
    revoked_grants = _revoke_record_access_grants(db, user.id, actor.id)

    record_audit(
        db,
        actor_id=actor.id,
        action="account_suspended",
        target_type="user",
        target_id=user.id,
        details=json.dumps(
            {
                "reason": user.suspension_reason,
                "revoked_sessions": revoked_sessions,
                "revoked_record_grants": revoked_grants,
            }
        ),
    )
    db.commit()
    db.refresh(user)
    return {
        "message": "Account suspended and active sessions revoked.",
        "data": technical_user_to_dict(user),
    }


@router.post("/users/{user_id}/reactivate")
def reactivate_user(
    user_id: str,
    payload: AccountReactivateRequest,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles(*_TECH_ADMIN_ROLES)),
) -> dict:
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )

    if not user.is_suspended:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Account is not suspended.",
        )

    previous_reason = user.suspension_reason
    user.is_suspended = False
    user.suspended_at = None
    user.suspended_by = None
    user.suspension_reason = ""

    record_audit(
        db,
        actor_id=actor.id,
        action="account_reactivated",
        target_type="user",
        target_id=user.id,
        details=json.dumps(
            {
                "previous_reason": previous_reason,
                "remarks": payload.remarks.strip(),
            }
        ),
    )
    db.commit()
    db.refresh(user)
    return {
        "message": "Account reactivated.",
        "data": technical_user_to_dict(user),
    }


@router.post("/record-access", status_code=201)
def grant_record_access(
    payload: RecordAccessGrantRequest,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles("president", "secretary")),
) -> dict:
    target_model = _RECORD_TARGET_MODELS[payload.record_type]
    if db.get(target_model, payload.record_id) is None:
        raise HTTPException(status_code=404, detail="Record not found.")

    target_user = db.get(User, payload.user_id)
    if target_user is None:
        raise HTTPException(status_code=404, detail="User not found.")
    if target_user.is_suspended or not target_user.is_activated:
        raise HTTPException(
            status_code=409,
            detail="Access cannot be granted to an inactive or suspended account.",
        )

    target_roles = set(target_user.roles)
    eligible = (
        "auditor" in target_roles
        and payload.record_type in _AUDITOR_RECORD_TYPES
    ) or (
        "executive_committee" in target_roles
        and payload.record_type in _EC_RECORD_TYPES
    )
    if not eligible:
        raise HTTPException(
            status_code=422,
            detail="The selected account role cannot receive this record type.",
        )

    expires_at = payload.expires_at
    if expires_at.tzinfo is None or expires_at.utcoffset() is None:
        raise HTTPException(
            status_code=422,
            detail="expires_at must include a timezone.",
        )
    expires_at = expires_at.astimezone(UTC)
    now = utcnow()
    reason = payload.reason.strip()
    if not reason:
        raise HTTPException(status_code=422, detail="reason must not be blank.")
    if expires_at <= now:
        raise HTTPException(
            status_code=422,
            detail="expires_at must be in the future.",
        )

    existing = db.scalar(
        select(RecordAccessGrant).where(
            RecordAccessGrant.user_id == target_user.id,
            RecordAccessGrant.record_type == payload.record_type,
            RecordAccessGrant.record_id == payload.record_id,
            RecordAccessGrant.revoked_at.is_(None),
            RecordAccessGrant.expires_at > now,
        )
    )
    if existing is not None:
        raise HTTPException(
            status_code=409,
            detail="This user already has active access to the record.",
        )

    grant = RecordAccessGrant(
        user_id=target_user.id,
        record_type=payload.record_type,
        record_id=payload.record_id,
        granted_by=actor.id,
        reason=reason,
        expires_at=expires_at,
    )
    db.add(grant)
    db.flush()
    record_audit(
        db,
        actor_id=actor.id,
        action="record_access_granted",
        target_type=payload.record_type,
        target_id=payload.record_id,
        details=json.dumps(
            {
                "grant_id": grant.id,
                "user_id": target_user.id,
                "reason": grant.reason,
                "expires_at": expires_at.isoformat(),
            }
        ),
    )
    db.commit()
    db.refresh(grant)
    return {
        "message": "Record access granted.",
        "data": {
            "id": grant.id,
            "user_id": grant.user_id,
            "record_type": grant.record_type,
            "record_id": grant.record_id,
            "reason": grant.reason,
            "expires_at": grant.expires_at.isoformat(),
        },
    }


@router.get("/record-access")
def list_record_access_grants(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("president", "secretary")),
) -> dict:
    rows = db.scalars(
        select(RecordAccessGrant).order_by(RecordAccessGrant.created_at.desc())
    ).all()
    return {
        "data": [
            {
                "id": grant.id,
                "user_id": grant.user_id,
                "record_type": grant.record_type,
                "record_id": grant.record_id,
                "granted_by": grant.granted_by,
                "reason": grant.reason,
                "expires_at": grant.expires_at.isoformat(),
                "revoked_at": grant.revoked_at.isoformat()
                if grant.revoked_at
                else None,
                "created_at": grant.created_at.isoformat(),
            }
            for grant in rows
        ]
    }


@router.post("/record-access/{grant_id}/revoke")
def revoke_record_access(
    grant_id: str,
    db: Session = Depends(get_db),
    actor: User = Depends(require_roles("president", "secretary")),
) -> dict:
    grant = db.get(RecordAccessGrant, grant_id)
    if grant is None:
        raise HTTPException(status_code=404, detail="Access grant not found.")
    if grant.revoked_at is not None:
        raise HTTPException(status_code=409, detail="Access grant is already revoked.")

    grant.revoked_at = utcnow()
    grant.revoked_by = actor.id
    record_audit(
        db,
        actor_id=actor.id,
        action="record_access_revoked",
        target_type=grant.record_type,
        target_id=grant.record_id,
        details=json.dumps({"grant_id": grant.id, "user_id": grant.user_id}),
    )
    db.commit()
    return {"message": "Record access revoked."}


__all__ = ["router"]
