import re
from datetime import date, datetime, time
from typing import Literal

from pydantic import BaseModel, Field, field_validator


def _validate_strong_password(value: str) -> str:
    if len(value) < 8:
        raise ValueError("Password must be at least 8 characters.")
    if not re.search(r"[A-Z]", value):
        raise ValueError("Password must include at least one uppercase letter.")
    if not re.search(r"[a-z]", value):
        raise ValueError("Password must include at least one lowercase letter.")
    if not re.search(r"[0-9]", value):
        raise ValueError("Password must include at least one number.")
    if not re.search(r"[^A-Za-z0-9\s]", value):
        raise ValueError("Password must include at least one special symbol.")
    return value

RoleName = Literal[
    "president",
    "secretary",
    "executive_committee",
    "member",
    "applicant",
    "system_admin",
    "auditor",
]
class LoginRequest(BaseModel):
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    password: str = Field(min_length=1, max_length=200)
    device_id: str = Field(min_length=1, max_length=160)


class VerifyOtpRequest(BaseModel):
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    otp: str = Field(pattern=r"^[0-9]{6}$")
    device_id: str = Field(min_length=1, max_length=160)


class ResendOtpRequest(BaseModel):
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    device_id: str = Field(min_length=1, max_length=160)


class ForgotPasswordRequest(BaseModel):
    mobile: str = Field(pattern=r"^[0-9]{10}$")


class ResetPasswordRequest(BaseModel):
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    otp: str = Field(pattern=r"^[0-9]{6}$")
    password: str = Field(min_length=8, max_length=200)

    @field_validator("password")
    @classmethod
    def check_password_strength(cls, v: str) -> str:
        return _validate_strong_password(v)


class ActivateRequest(BaseModel):
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    membership_no: str = Field(min_length=1, max_length=40)


class ActivateVerifyRequest(BaseModel):
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    membership_no: str = Field(min_length=1, max_length=40)
    otp: str = Field(pattern=r"^[0-9]{6}$")
    password: str = Field(min_length=8, max_length=200)
    device_id: str = Field(min_length=1, max_length=160)

    @field_validator("password")
    @classmethod
    def check_password_strength(cls, v: str) -> str:
        return _validate_strong_password(v)


class EventRegistrationRequest(BaseModel):
    delegates: int = Field(default=1, ge=1, le=10)


NoticeCategory = Literal["announcement", "circular"]


class NoticeCreateRequest(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    message: str = Field(default="", max_length=10000)
    category: NoticeCategory
    category_label: str = Field(default="", max_length=60)
    attachment_name: str | None = Field(default=None, max_length=200)
    attachment_url: str | None = Field(default=None, max_length=400)


class EventCreateRequest(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    date: str = Field(default="", max_length=40)
    time: str = Field(default="", max_length=80)
    venue: str = Field(default="", max_length=200)
    category: str = Field(default="", max_length=60)
    seats_left: int = Field(default=0, ge=-1)
    description: str = Field(default="", max_length=10000)


class MeetingCreateRequest(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    mode: Literal["online", "offline"] = "offline"
    date: date
    time: time
    location: str = Field(default="", max_length=200)
    agenda: str = Field(default="", max_length=10000)
    link: str | None = Field(default=None, max_length=500)
    duration_minutes: int = Field(default=60, ge=1, le=1440)


class SupportTicketRequest(BaseModel):
    category: str = Field(min_length=1, max_length=80)
    subject: str = Field(min_length=1, max_length=200)
    message: str = Field(min_length=1, max_length=5000)


class SupportTicketStatusRequest(BaseModel):
    status: Literal["open", "in_progress", "resolved", "closed"]


class PropertyCreateRequest(BaseModel):
    name: str = Field(min_length=1, max_length=160)
    category: str = Field(default="", max_length=80)
    location: str = Field(default="", max_length=200)
    district: str = Field(default="", max_length=120)
    registration_no: str = Field(default="", max_length=80)
    room_count: int = Field(default=0, ge=0, le=10000)
    rooms: list[dict] = Field(default_factory=list)
    amenities: list[str] = Field(default_factory=list)
    outlets: list[dict] = Field(default_factory=list)  # restaurants
    banquet_halls: list[dict] = Field(default_factory=list)
    gallery: list[str] = Field(default_factory=list)


class PropertyReviewRequest(BaseModel):
    reason: str = Field(default="", max_length=1000)


class ProfileUpdateRequest(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    email: str | None = Field(default=None, max_length=160)
    mobile: str | None = Field(default=None, pattern=r"^[0-9]{10}$")


class AdminMemberCreateRequest(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    email: str = Field(default="", max_length=160)
    member_id: str = Field(min_length=1, max_length=40)
    role: RoleName | None = Field(default=None)


class AdminMemberUpdateRequest(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    mobile: str | None = Field(default=None, pattern=r"^[0-9]{10}$")
    email: str | None = Field(default=None, max_length=160)
    member_id: str | None = Field(default=None, min_length=1, max_length=40)
    property_name: str | None = Field(default=None, max_length=160)
    membership_status: str | None = Field(default=None, max_length=40)
    role: RoleName | None = Field(default=None)


class RoleAssignRequest(BaseModel):
    role: RoleName
    remarks: str = Field(default="", max_length=500)


class AccountSuspendRequest(BaseModel):
    reason: str = Field(default="", max_length=500)


class AccountReactivateRequest(BaseModel):
    remarks: str = Field(default="", max_length=500)


RecordType = Literal[
    "application",
    "audit_log",
    "incident",
    "meeting",
    "member",
    "property",
]


class RecordAccessGrantRequest(BaseModel):
    user_id: str = Field(min_length=1, max_length=64)
    record_type: RecordType
    record_id: str = Field(min_length=1, max_length=64)
    reason: str = Field(min_length=1, max_length=500)
    expires_at: datetime


class ApplicationCreateRequest(BaseModel):
    applicant_name: str = Field(min_length=1, max_length=120)
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    property_name: str = Field(default="", max_length=160)
    property_address: str = Field(default="", max_length=300)
    room_count: int = Field(default=0, ge=0, le=10000)


class SafetyIncidentCreateRequest(BaseModel):
    category: str = Field(min_length=1, max_length=80)
    description: str = Field(min_length=1, max_length=5000)
    location: str = Field(default="", max_length=200)

PropertyUpdateRequest = PropertyCreateRequest
