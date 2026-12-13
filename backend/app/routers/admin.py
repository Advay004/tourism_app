from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_roles
from ..models import Property, User
from ..schemas import AdminMemberCreateRequest, AdminMemberUpdateRequest
from ..serializers import user_to_dict

router = APIRouter(prefix="/admin", tags=["admin"])

_ADMIN_ROLES = ("president", "secretary", "treasurer", "tech_coordinator")


def _find_property(db: Session, name: str) -> Property | None:
    normalized = name.strip()
    if not normalized:
        return None
    return db.scalar(
        select(Property).where(Property.name == normalized)
    )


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


@router.get("/members")
def list_members(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_ADMIN_ROLES)),
) -> dict:
    rows = db.scalars(
        select(User).order_by(User.created_at, User.id)
    ).all()
    return {"data": [user_to_dict(row) for row in rows]}


@router.get("/properties")
def list_properties(
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_ADMIN_ROLES)),
) -> dict:
    rows = db.scalars(
        select(Property).order_by(Property.name)
    ).all()
    return {
        "data": [
            {"id": p.id, "name": p.name, "category": p.category}
            for p in rows
        ]
    }


@router.post("/members", status_code=201)
def create_member(
    payload: AdminMemberCreateRequest,
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_ADMIN_ROLES)),
) -> dict:
    if db.scalar(select(User).where(User.mobile == payload.mobile)) is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A member with this mobile number already exists.",
        )
    if db.scalar(
        select(User).where(User.member_id == payload.member_id)
    ) is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A member with this membership number already exists.",
        )

    prop = _get_or_create_property(db, payload.property_name)

    user = User(
        name=payload.name.strip(),
        mobile=payload.mobile,
        email=payload.email.strip(),
        member_id=payload.member_id.strip(),
        role=payload.role.strip() or "member",
        property_id=prop.id if prop else None,
        membership_status=payload.membership_status.strip() or "Pending Activation",
        valid_till=payload.valid_till.strip(),
        is_activated=False,
        password_hash=None,
    )
    db.add(user)
    db.commit()
    db.refresh(user)

    return {
        "message": "Member created. They can activate their account with their mobile and membership number.",
        "data": user_to_dict(user),
    }


@router.patch("/members/{user_id}")
def update_member(
    user_id: str,
    payload: AdminMemberUpdateRequest,
    db: Session = Depends(get_db),
    _: User = Depends(require_roles(*_ADMIN_ROLES)),
) -> dict:
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Member not found."
        )

    if payload.mobile is not None and payload.mobile != user.mobile:
        if db.scalar(
            select(User).where(
                User.mobile == payload.mobile, User.id != user_id
            )
        ) is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="A member with this mobile number already exists.",
            )
        user.mobile = payload.mobile

    if payload.member_id is not None and payload.member_id != user.member_id:
        if db.scalar(
            select(User).where(
                User.member_id == payload.member_id, User.id != user_id
            )
        ) is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="A member with this membership number already exists.",
            )
        user.member_id = payload.member_id.strip()

    if payload.name is not None:
        user.name = payload.name.strip()
    if payload.email is not None:
        user.email = payload.email.strip()
    if payload.role is not None and payload.role.strip():
        user.role = payload.role.strip()
    if payload.membership_status is not None:
        user.membership_status = payload.membership_status.strip()
    if payload.valid_till is not None:
        user.valid_till = payload.valid_till.strip()

    if payload.property_name is not None:
        prop = _get_or_create_property(db, payload.property_name)
        user.property_id = prop.id if prop else None

    db.commit()
    db.refresh(user)
    return {"message": "Member updated.", "data": user_to_dict(user)}


@router.delete("/members/{user_id}", status_code=204)
def delete_member(
    user_id: str,
    db: Session = Depends(get_db),
    current: User = Depends(require_roles(*_ADMIN_ROLES)),
) -> None:
    if current.id == user_id:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="You cannot delete your own account.",
        )
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Member not found."
        )
    if user.is_activated and user.password_hash:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Activated members cannot be deleted. Deactivate first.",
        )
    db.delete(user)
    db.commit()


__all__ = ["router"]
