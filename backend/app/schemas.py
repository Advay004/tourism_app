from pydantic import BaseModel, Field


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
    password: str = Field(min_length=6, max_length=200)


class ActivateRequest(BaseModel):
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    membership_no: str = Field(min_length=1, max_length=40)


class ActivateVerifyRequest(BaseModel):
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    membership_no: str = Field(min_length=1, max_length=40)
    otp: str = Field(pattern=r"^[0-9]{6}$")
    password: str = Field(min_length=6, max_length=200)
    device_id: str = Field(min_length=1, max_length=160)


class EventRegistrationRequest(BaseModel):
    delegates: int = Field(default=1, ge=1, le=10)


class SupportTicketRequest(BaseModel):
    category: str = Field(min_length=1, max_length=80)
    subject: str = Field(min_length=1, max_length=200)
    message: str = Field(min_length=1, max_length=5000)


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


class AdminMemberCreateRequest(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    mobile: str = Field(pattern=r"^[0-9]{10}$")
    email: str = Field(default="", max_length=160)
    member_id: str = Field(min_length=1, max_length=40)
    role: str = Field(default="member", max_length=40)
    property_name: str = Field(default="", max_length=160)
    membership_status: str = Field(default="Pending Activation", max_length=40)
    valid_till: str = Field(default="", max_length=40)


class AdminMemberUpdateRequest(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    mobile: str | None = Field(default=None, pattern=r"^[0-9]{10}$")
    email: str | None = Field(default=None, max_length=160)
    member_id: str | None = Field(default=None, min_length=1, max_length=40)
    role: str | None = Field(default=None, max_length=40)
    property_name: str | None = Field(default=None, max_length=160)
    membership_status: str | None = Field(default=None, max_length=40)
    valid_till: str | None = Field(default=None, max_length=40)


class PaymentCreateRequest(BaseModel):
    subscription_id: str | None = None
    amount: int = Field(ge=0)
    method: str = Field(default="upi", max_length=20)
    reference: str = Field(default="", max_length=120)


class SubscriptionCreateRequest(BaseModel):
    user_id: str = Field(min_length=1, max_length=64)
    period: str = Field(min_length=1, max_length=40)
    amount: int = Field(ge=0)
    due_date: str = Field(default="", max_length=40)


class WaiverCreateRequest(BaseModel):
    reason: str = Field(min_length=1, max_length=2000)
    amount: int = Field(default=0, ge=0)


class WaiverDecisionRequest(BaseModel):
    decision: str = Field(pattern=r"^(approved|rejected)$")
    decision_note: str = Field(default="", max_length=2000)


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
