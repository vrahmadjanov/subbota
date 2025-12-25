from typing import Optional, List, Dict
from pydantic import BaseModel, ConfigDict
from datetime import datetime


class TemplateBase(BaseModel):
    template_code: str
    name: str
    channel: str
    subject: Optional[str] = None
    body_template: str
    is_active: bool = True


class TemplateCreate(TemplateBase):
    pass


class TemplateResponse(TemplateBase):
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class TaskBase(BaseModel):
    scheduled_at: datetime
    event_type: str
    appointment_id: int
    channel: str
    template_code: str
    template_params: Optional[str] = None
    recipient_phone: Optional[str] = None
    recipient_email: Optional[str] = None
    idempotency_key: Optional[str] = None


class TaskCreate(TaskBase):
    pass


class TaskResponse(TaskBase):
    notification_id: int
    status: str
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class AttemptCreate(BaseModel):
    attempt_no: int
    result_status: str
    error_code: Optional[str] = None
    error_message: Optional[str] = None
    finished_at: Optional[datetime] = None


class AttemptResponse(AttemptCreate):
    attempt_id: int
    notification_id: int
    started_at: datetime

    model_config = ConfigDict(from_attributes=True)


class ProviderBase(BaseModel):
    channel: str
    name: str
    token: str
    is_active: bool = True


class ProviderCreate(ProviderBase):
    pass


class ProviderResponse(ProviderBase):
    provider_id: int
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)

