from __future__ import annotations

import uuid
from datetime import UTC, datetime

from sqlalchemy import (
    Boolean,
    DateTime,
    ForeignKey,
    Integer,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .database import Base

VALID_ROLES: tuple[str, ...] = (
    "president",
    "secretary",
    "executive_committee",
    "member",
    "applicant",
    "system_admin",
    "auditor",
)

ROLE_PRIORITY: tuple[str, ...] = (
    "president",
    "secretary",
    "executive_committee",
    "auditor",
    "system_admin",
    "member",
    "applicant",
)


def new_id(prefix: str = "") -> str:
    token = uuid.uuid4().hex
    return f"{prefix}{token}" if prefix else token


def utcnow() -> datetime:
    return datetime.now(UTC)


class Property(Base):
    __tablename__ = "properties"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("prp_")
    )
    user_id: Mapped[str | None] = mapped_column(
        String(64), nullable=True, index=True
    )
    name: Mapped[str] = mapped_column(String(160), nullable=False)
    category: Mapped[str] = mapped_column(String(80), default="")
    location: Mapped[str] = mapped_column(String(200), default="")
    district: Mapped[str] = mapped_column(String(120), default="")
    registration_no: Mapped[str] = mapped_column(String(80), default="")
    room_count: Mapped[int] = mapped_column(Integer, default=0)
    gallery: Mapped[str] = mapped_column(Text, default="[]")  # JSON list of image urls
    approval_status: Mapped[str] = mapped_column(
        String(20), default="pending", server_default="pending", index=True
    )
    pending_changes: Mapped[str] = mapped_column(Text, default="{}", server_default="{}")
    rejection_reason: Mapped[str] = mapped_column(String(1000), default="")
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )

    rooms: Mapped[list[PropertyRoom]] = relationship(
        back_populates="property",
        cascade="all, delete-orphan",
        order_by="PropertyRoom.id",
    )
    amenities: Mapped[list[PropertyAmenity]] = relationship(
        back_populates="property",
        cascade="all, delete-orphan",
        order_by="PropertyAmenity.id",
    )
    outlets: Mapped[list[PropertyOutlet]] = relationship(
        back_populates="property",
        cascade="all, delete-orphan",
        order_by="PropertyOutlet.id",
    )
    staff: Mapped[list[PropertyStaff]] = relationship(
        back_populates="property",
        cascade="all, delete-orphan",
        order_by="PropertyStaff.id",
    )


class PropertyRequestHistory(Base):
    __tablename__ = "property_request_history"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("prh_")
    )
    property_id: Mapped[str | None] = mapped_column(
        ForeignKey("properties.id", ondelete="SET NULL"), nullable=True, index=True
    )
    owner_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    request_type: Mapped[str] = mapped_column(String(20), default="addition")
    status: Mapped[str] = mapped_column(String(20), default="pending", index=True)
    original_details: Mapped[str] = mapped_column(Text, default="{}")
    requested_details: Mapped[str] = mapped_column(Text, default="{}")
    decision_reason: Mapped[str] = mapped_column(String(1000), default="")
    submitted_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)
    reviewed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    reviewed_by: Mapped[str | None] = mapped_column(String(64), nullable=True)


class PropertyRoom(Base):
    __tablename__ = "property_rooms"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("room_")
    )
    property_id: Mapped[str] = mapped_column(
        ForeignKey("properties.id", ondelete="CASCADE"), index=True
    )
    type: Mapped[str] = mapped_column(String(120), default="")
    count: Mapped[str] = mapped_column(String(60), default="")
    price: Mapped[str] = mapped_column(String(60), default="")

    property: Mapped[Property] = relationship(back_populates="rooms")


class PropertyAmenity(Base):
    __tablename__ = "property_amenities"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("amn_")
    )
    property_id: Mapped[str] = mapped_column(
        ForeignKey("properties.id", ondelete="CASCADE"), index=True
    )
    name: Mapped[str] = mapped_column(String(80), default="")

    property: Mapped[Property] = relationship(back_populates="amenities")


class PropertyOutlet(Base):
    __tablename__ = "property_outlets"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("out_")
    )
    property_id: Mapped[str] = mapped_column(
        ForeignKey("properties.id", ondelete="CASCADE"), index=True
    )
    kind: Mapped[str] = mapped_column(String(20), default="outlet")
    name: Mapped[str] = mapped_column(String(120), default="")
    description: Mapped[str] = mapped_column(String(200), default="")

    property: Mapped[Property] = relationship(back_populates="outlets")


class PropertyStaff(Base):
    __tablename__ = "property_staff"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("stf_")
    )
    property_id: Mapped[str] = mapped_column(
        ForeignKey("properties.id", ondelete="CASCADE"), index=True
    )
    name: Mapped[str] = mapped_column(String(120), default="")
    role: Mapped[str] = mapped_column(String(120), default="")
    status: Mapped[str] = mapped_column(String(40), default="Active Access")

    property: Mapped[Property] = relationship(back_populates="staff")


class User(Base):
    __tablename__ = "users"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("usr_")
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    mobile: Mapped[str] = mapped_column(
        String(16), unique=True, index=True, nullable=False
    )
    email: Mapped[str] = mapped_column(String(160), default="")
    password_hash: Mapped[str | None] = mapped_column(String(255), nullable=True)
    role: Mapped[str] = mapped_column(String(40), default="member", index=True)
    member_id: Mapped[str] = mapped_column(
        String(40), unique=True, index=True, nullable=False
    )
    property_id: Mapped[str | None] = mapped_column(
        ForeignKey("properties.id", ondelete="SET NULL"), nullable=True
    )
    membership_status: Mapped[str] = mapped_column(String(40), default="Active")
    valid_till: Mapped[str] = mapped_column(String(40), default="")
    is_activated: Mapped[bool] = mapped_column(Boolean, default=True)
    is_suspended: Mapped[bool] = mapped_column(Boolean, default=False, index=True)
    suspended_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    suspended_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    suspension_reason: Mapped[str] = mapped_column(String(500), default="")
    avatar_url: Mapped[str | None] = mapped_column(String(300), nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )

    property_ref: Mapped[Property | None] = relationship(foreign_keys=[property_id])
    role_assignments: Mapped[list[UserRoleAssignment]] = relationship(
        back_populates="user",
        cascade="all, delete-orphan",
        lazy="selectin",
    )

    @property
    def roles(self) -> list[str]:
        assigned = {ra.role for ra in self.role_assignments}
        if not assigned and self.role in VALID_ROLES:
            assigned.add(self.role)
        return [r for r in ROLE_PRIORITY if r in assigned] + sorted(
            assigned - set(ROLE_PRIORITY)
        )


class UserRoleAssignment(Base):
    __tablename__ = "user_roles"
    __table_args__ = (
        UniqueConstraint("user_id", "role", name="uq_user_role"),
    )

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("uro_")
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    role: Mapped[str] = mapped_column(String(40), nullable=False, index=True)
    assigned_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    assigned_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )

    user: Mapped[User] = relationship(back_populates="role_assignments")


class Device(Base):
    __tablename__ = "devices"
    __table_args__ = (
        UniqueConstraint("user_id", "device_id", name="uq_device_user"),
    )

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("dev_")
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    device_id: Mapped[str] = mapped_column(String(160), nullable=False)
    verified_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )


class OtpCode(Base):
    __tablename__ = "otp_codes"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("otp_")
    )
    mobile: Mapped[str] = mapped_column(String(16), index=True, nullable=False)
    purpose: Mapped[str] = mapped_column(String(20), index=True, nullable=False)
    code_hash: Mapped[str] = mapped_column(String(128), nullable=False)
    expires_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    attempts: Mapped[int] = mapped_column(Integer, default=0)
    consumed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )


class AuthSession(Base):
    __tablename__ = "auth_sessions"

    jti: Mapped[str] = mapped_column(String(64), primary_key=True)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    device_id: Mapped[str] = mapped_column(String(160), default="")
    expires_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    revoked_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )


class Notice(Base):
    __tablename__ = "notices"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("not_")
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    message: Mapped[str] = mapped_column(Text, default="")
    category: Mapped[str] = mapped_column(String(20), default="announcement")
    category_label: Mapped[str] = mapped_column(
        String(60), default="Announcement"
    )
    published_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )
    attachment_name: Mapped[str | None] = mapped_column(
        String(200), nullable=True
    )
    attachment_url: Mapped[str | None] = mapped_column(
        String(400), nullable=True
    )


class Event(Base):
    __tablename__ = "events"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("evt_")
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    date_label: Mapped[str] = mapped_column(String(40), default="")
    time_label: Mapped[str] = mapped_column(String(80), default="")
    venue: Mapped[str] = mapped_column(String(200), default="")
    category: Mapped[str] = mapped_column(String(60), default="")
    seats_left: Mapped[int] = mapped_column(Integer, default=0)
    description: Mapped[str] = mapped_column(Text, default="")
    is_past: Mapped[bool] = mapped_column(Boolean, default=False)
    attendees: Mapped[str] = mapped_column(String(120), default="")
    minutes_url: Mapped[str | None] = mapped_column(String(400), nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )


class EventRegistration(Base):
    __tablename__ = "event_registrations"
    __table_args__ = (
        UniqueConstraint("event_id", "user_id", name="uq_event_user"),
    )

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("reg_")
    )
    event_id: Mapped[str] = mapped_column(
        ForeignKey("events.id", ondelete="CASCADE"), index=True
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    delegates: Mapped[int] = mapped_column(Integer, default=1)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )


class Benefit(Base):
    __tablename__ = "benefits"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("ben_")
    )
    category: Mapped[str] = mapped_column(String(60), default="")
    title: Mapped[str] = mapped_column(String(160), nullable=False)
    partner: Mapped[str] = mapped_column(String(160), default="")
    description: Mapped[str] = mapped_column(Text, default="")
    code: Mapped[str] = mapped_column(String(40), default="")
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)


class GalleryItem(Base):
    __tablename__ = "gallery_items"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("img_")
    )
    title: Mapped[str] = mapped_column(String(160), nullable=False)
    category: Mapped[str] = mapped_column(String(60), default="Gallery")
    image_url: Mapped[str] = mapped_column(String(500), default="")
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class MembershipApplication(Base):
    __tablename__ = "membership_applications"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("app_")
    )
    applicant_name: Mapped[str] = mapped_column(String(120), nullable=False)
    mobile: Mapped[str] = mapped_column(String(16), nullable=False)
    email: Mapped[str] = mapped_column(String(160), default="")
    property_name: Mapped[str] = mapped_column(String(160), default="")
    property_address: Mapped[str] = mapped_column(String(300), default="")
    room_count: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(30), default="submitted")  # submitted, under_review, provisional, approved, rejected
    reviewed_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class Meeting(Base):
    __tablename__ = "meetings"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("mtg_")
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    agenda: Mapped[str] = mapped_column(Text, default="")
    venue: Mapped[str] = mapped_column(String(200), default="")
    meeting_mode: Mapped[str] = mapped_column(String(20), default="offline")
    meeting_link: Mapped[str | None] = mapped_column(String(500), nullable=True)
    duration_minutes: Mapped[int] = mapped_column(Integer, default=60)
    scheduled_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    created_by: Mapped[str] = mapped_column(String(64), nullable=False)
    authorised_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    status: Mapped[str] = mapped_column(String(20), default="draft")  # draft, authorised, completed, cancelled
    minutes_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class MeetingRsvp(Base):
    __tablename__ = "meeting_rsvps"
    __table_args__ = (UniqueConstraint("meeting_id", "user_id", name="uq_meeting_user"),)

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("rsvp_")
    )
    meeting_id: Mapped[str] = mapped_column(
        ForeignKey("meetings.id", ondelete="CASCADE"), index=True
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    status: Mapped[str] = mapped_column(String(20), default="attending")  # attending, not_attending, maybe
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class SafetyIncident(Base):
    __tablename__ = "safety_incidents"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("inc_")
    )
    reporter_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    category: Mapped[str] = mapped_column(String(80), default="incident")
    description: Mapped[str] = mapped_column(Text, default="")
    location: Mapped[str] = mapped_column(String(200), default="")
    status: Mapped[str] = mapped_column(String(20), default="open")  # open, in_review, closed
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class AuditLog(Base):
    __tablename__ = "audit_logs"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("aud_")
    )
    actor_id: Mapped[str | None] = mapped_column(String(64), nullable=True, index=True)
    action: Mapped[str] = mapped_column(String(80), nullable=False)
    target_type: Mapped[str] = mapped_column(String(40), default="")
    target_id: Mapped[str] = mapped_column(String(64), default="")
    details: Mapped[str] = mapped_column(Text, default="")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, index=True)


class RecordAccessGrant(Base):
    __tablename__ = "record_access_grants"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("rag_")
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    record_type: Mapped[str] = mapped_column(String(40), nullable=False, index=True)
    record_id: Mapped[str] = mapped_column(String(64), nullable=False, index=True)
    granted_by: Mapped[str] = mapped_column(String(64), nullable=False)
    reason: Mapped[str] = mapped_column(String(500), nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    revoked_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    revoked_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class ByeLaw(Base):
    __tablename__ = "byelaws"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("byl_")
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    version: Mapped[str] = mapped_column(String(40), default="1.0")
    content: Mapped[str] = mapped_column(Text, default="")
    published_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class SupportTicket(Base):
    __tablename__ = "support_tickets"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("tkt_")
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    category: Mapped[str] = mapped_column(String(80), default="")
    subject: Mapped[str] = mapped_column(String(200), default="")
    message: Mapped[str] = mapped_column(Text, default="")
    status: Mapped[str] = mapped_column(String(20), default="open")
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )
