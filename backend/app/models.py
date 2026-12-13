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
    avatar_url: Mapped[str | None] = mapped_column(String(300), nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )

    property: Mapped[Property | None] = relationship(foreign_keys=[property_id])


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


class Document(Base):
    __tablename__ = "documents"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("doc_")
    )
    title: Mapped[str] = mapped_column(String(240), nullable=False)
    category: Mapped[str] = mapped_column(String(120), default="")
    group_key: Mapped[str] = mapped_column(String(40), default="documents")
    file_size: Mapped[str] = mapped_column(String(40), default="")
    date_label: Mapped[str] = mapped_column(String(40), default="")
    file_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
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
    documents: Mapped[str] = mapped_column(Text, default="")  # JSON list
    admission_fee: Mapped[int] = mapped_column(Integer, default=7500)
    admission_fee_paid: Mapped[bool] = mapped_column(Boolean, default=False)
    status: Mapped[str] = mapped_column(String(30), default="submitted")  # submitted, under_review, provisional, approved, rejected
    reviewed_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class Subscription(Base):
    __tablename__ = "subscriptions"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("sub_")
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    period: Mapped[str] = mapped_column(String(40), default="")  # e.g. 2026-2027
    amount: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(20), default="due")  # due, paid, waived, overdue
    due_date: Mapped[str] = mapped_column(String(40), default="")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class Payment(Base):
    __tablename__ = "payments"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("pay_")
    )
    subscription_id: Mapped[str | None] = mapped_column(
        ForeignKey("subscriptions.id", ondelete="SET NULL"), nullable=True, index=True
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    amount: Mapped[int] = mapped_column(Integer, default=0)
    method: Mapped[str] = mapped_column(String(20), default="upi")  # cash, bank, upi
    reference: Mapped[str] = mapped_column(String(120), default="")
    status: Mapped[str] = mapped_column(String(20), default="pending")  # pending, verified, rejected
    verified_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    receipt_no: Mapped[str] = mapped_column(String(60), default="")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class WaiverRequest(Base):
    __tablename__ = "waiver_requests"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("wvr_")
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    reason: Mapped[str] = mapped_column(Text, default="")
    amount: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(20), default="submitted")  # submitted, under_review, approved, rejected, implemented
    committee_decision: Mapped[str] = mapped_column(Text, default="")
    decided_by: Mapped[str | None] = mapped_column(String(64), nullable=True)
    implemented_by_president: Mapped[bool] = mapped_column(Boolean, default=False)
    implemented_by_secretary: Mapped[bool] = mapped_column(Boolean, default=False)
    recorded_by_treasurer: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class Meeting(Base):
    __tablename__ = "meetings"

    id: Mapped[str] = mapped_column(
        String(64), primary_key=True, default=lambda: new_id("mtg_")
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    agenda: Mapped[str] = mapped_column(Text, default="")
    venue: Mapped[str] = mapped_column(String(200), default="")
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
