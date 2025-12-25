"""
Pydantic схемы для валидации данных
"""
from pydantic import BaseModel, EmailStr, Field, ConfigDict
from typing import Optional, List, Dict, Any
from datetime import date, datetime, time
from decimal import Decimal
from enum import Enum


# Enum типы
class EmployeePosition(str, Enum):
    admin = "admin"
    operator = "operator"
    lab_assistant = "lab_assistant"


class SlotStatus(str, Enum):
    free = "free"
    busy = "busy"
    cancelled = "cancelled"


class AppointmentStatus(str, Enum):
    active = "active"
    completed = "completed"
    cancelled = "cancelled"
    no_show = "no_show"


class NotificationType(str, Enum):
    email = "email"
    sms = "sms"


# ============================================
# Patient Schemas
# ============================================

class PatientBase(BaseModel):
    last_name: str = Field(..., min_length=1, max_length=100)
    first_name: str = Field(..., min_length=1, max_length=100)
    middle_name: Optional[str] = Field(None, max_length=100)
    phone: str = Field(..., min_length=10, max_length=20)
    email: Optional[EmailStr] = None
    birth_date: date


class PatientCreate(PatientBase):
    pass


class PatientUpdate(BaseModel):
    last_name: Optional[str] = Field(None, min_length=1, max_length=100)
    first_name: Optional[str] = Field(None, min_length=1, max_length=100)
    middle_name: Optional[str] = Field(None, max_length=100)
    phone: Optional[str] = Field(None, min_length=10, max_length=20)
    email: Optional[EmailStr] = None
    birth_date: Optional[date] = None


class PatientResponse(PatientBase):
    patient_id: int
    created_at: datetime
    
    model_config = ConfigDict(from_attributes=True)


# ============================================
# Branch Schemas
# ============================================

class BranchBase(BaseModel):
    name: str = Field(..., min_length=1, max_length=200)
    address: str = Field(..., min_length=1, max_length=500)
    phone: str = Field(..., min_length=10, max_length=20)
    working_hours: Dict[str, str]
    is_active: bool = True


class BranchCreate(BranchBase):
    pass


class BranchUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=200)
    address: Optional[str] = Field(None, min_length=1, max_length=500)
    phone: Optional[str] = Field(None, min_length=10, max_length=20)
    working_hours: Optional[Dict[str, str]] = None
    is_active: Optional[bool] = None


class BranchResponse(BranchBase):
    branch_id: int
    
    model_config = ConfigDict(from_attributes=True)


# ============================================
# Service Schemas
# ============================================

class ServiceBase(BaseModel):
    code: str = Field(..., min_length=1, max_length=50)
    name: str = Field(..., min_length=1, max_length=300)
    description: Optional[str] = None
    price: Decimal = Field(..., gt=0, decimal_places=2)
    duration_minutes: int = Field(..., gt=0)
    preparation_info: Optional[str] = None
    is_active: bool = True


class ServiceCreate(ServiceBase):
    pass


class ServiceUpdate(BaseModel):
    code: Optional[str] = Field(None, min_length=1, max_length=50)
    name: Optional[str] = Field(None, min_length=1, max_length=300)
    description: Optional[str] = None
    price: Optional[Decimal] = Field(None, gt=0, decimal_places=2)
    duration_minutes: Optional[int] = Field(None, gt=0)
    preparation_info: Optional[str] = None
    is_active: Optional[bool] = None


class ServiceResponse(ServiceBase):
    service_id: int
    
    model_config = ConfigDict(from_attributes=True)


# ============================================
# Employee Schemas
# ============================================

class EmployeeBase(BaseModel):
    branch_id: int
    last_name: str = Field(..., min_length=1, max_length=100)
    first_name: str = Field(..., min_length=1, max_length=100)
    middle_name: Optional[str] = Field(None, max_length=100)
    position: EmployeePosition
    phone: str = Field(..., min_length=10, max_length=20)
    email: Optional[EmailStr] = None
    is_active: bool = True


class EmployeeCreate(EmployeeBase):
    pass


class EmployeeUpdate(BaseModel):
    branch_id: Optional[int] = None
    last_name: Optional[str] = Field(None, min_length=1, max_length=100)
    first_name: Optional[str] = Field(None, min_length=1, max_length=100)
    middle_name: Optional[str] = Field(None, max_length=100)
    position: Optional[EmployeePosition] = None
    phone: Optional[str] = Field(None, min_length=10, max_length=20)
    email: Optional[EmailStr] = None
    is_active: Optional[bool] = None


class EmployeeResponse(EmployeeBase):
    employee_id: int
    
    model_config = ConfigDict(from_attributes=True)


# ============================================
# Schedule Schemas
# ============================================

class ScheduleBase(BaseModel):
    branch_id: int
    employee_id: int
    date: date
    start_time: time
    end_time: time
    max_patients: int = Field(default=1, ge=1)
    slot_status: SlotStatus = SlotStatus.free


class ScheduleCreate(ScheduleBase):
    pass


class ScheduleUpdate(BaseModel):
    employee_id: Optional[int] = None
    start_time: Optional[time] = None
    end_time: Optional[time] = None
    max_patients: Optional[int] = Field(None, ge=1)
    slot_status: Optional[SlotStatus] = None


class ScheduleResponse(ScheduleBase):
    schedule_id: int
    current_patients: int
    
    model_config = ConfigDict(from_attributes=True)


# ============================================
# Appointment Schemas
# ============================================

class AppointmentServiceCreate(BaseModel):
    service_id: int
    quantity: int = Field(default=1, ge=1)
    price: Decimal = Field(..., gt=0, decimal_places=2)


class AppointmentServiceResponse(BaseModel):
    service_id: int
    quantity: int
    price: Decimal
    
    model_config = ConfigDict(from_attributes=True)


class AppointmentBase(BaseModel):
    patient_id: int
    branch_id: int
    schedule_id: int
    created_by: str = Field(..., min_length=1, max_length=50)
    patient_notes: Optional[str] = None


class AppointmentCreate(AppointmentBase):
    services: List[AppointmentServiceCreate] = Field(..., min_items=1)


class AppointmentUpdate(BaseModel):
    schedule_id: Optional[int] = None
    appointment_status: Optional[AppointmentStatus] = None
    patient_notes: Optional[str] = None
    actual_visit_time: Optional[datetime] = None


class AppointmentStatusUpdate(BaseModel):
    status: AppointmentStatus
    changed_by: str = Field(..., min_length=1, max_length=50)
    notes: Optional[str] = None


class AppointmentResponse(BaseModel):
    appointment_id: int
    patient_id: int
    branch_id: int
    schedule_id: int
    appointment_number: str
    appointment_date: datetime
    appointment_status: AppointmentStatus
    created_by: str
    patient_notes: Optional[str]
    confirmation_sent: bool
    actual_visit_time: Optional[datetime]
    services: List[AppointmentServiceResponse] = []
    
    model_config = ConfigDict(from_attributes=True)


# ============================================
# Notification Schemas
# ============================================

class NotificationOutboxCreate(BaseModel):
    appointment_id: int
    event_type: str = Field(..., max_length=500)
    notification_type: NotificationType
    recipient_phone: Optional[str] = Field(None, max_length=15)
    recipient_email: Optional[str] = Field(None, max_length=50)
    template_code: str = Field(..., max_length=50)
    template_params: Optional[Dict[str, Any]] = None
    scheduled_at: Optional[datetime] = None


class NotificationOutboxResponse(BaseModel):
    outbox_id: int
    appointment_id: int
    created_at: datetime
    event_type: str
    notification_type: NotificationType
    recipient_phone: Optional[str]
    recipient_email: Optional[str]
    template_code: str
    template_params: Optional[Dict[str, Any]]
    scheduled_at: Optional[datetime]
    exported_at: Optional[datetime]
    export_status: Optional[str]
    
    model_config = ConfigDict(from_attributes=True)


# ============================================
# Additional Response Schemas
# ============================================

class PaginatedResponse(BaseModel):
    """Схема для пагинированных ответов"""
    items: List[Any]
    total: int
    page: int
    page_size: int
    total_pages: int


class MessageResponse(BaseModel):
    """Схема для простых сообщений"""
    message: str
    detail: Optional[str] = None


class ErrorResponse(BaseModel):
    """Схема для ошибок"""
    error: str
    detail: Optional[str] = None

