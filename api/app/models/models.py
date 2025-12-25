"""
SQLAlchemy модели для базы данных медицинской лаборатории
"""
from sqlalchemy import (
    Column, Integer, String, Date, DateTime, Boolean, Numeric, Time,
    ForeignKey, Text, CheckConstraint, JSON, BigInteger, Enum
)
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
import enum

from app.core.database import Base


# Enum типы
class EmployeePosition(str, enum.Enum):
    admin = "admin"
    operator = "operator"
    lab_assistant = "lab_assistant"


class SlotStatus(str, enum.Enum):
    free = "free"
    busy = "busy"
    cancelled = "cancelled"


class AppointmentStatus(str, enum.Enum):
    active = "active"
    completed = "completed"
    cancelled = "cancelled"
    no_show = "no_show"


class NotificationType(str, enum.Enum):
    email = "email"
    sms = "sms"


# Модели таблиц

class Patient(Base):
    """Пациенты клиники"""
    __tablename__ = "patient"
    
    patient_id = Column(Integer, primary_key=True, index=True)
    last_name = Column(String(100), nullable=False)
    first_name = Column(String(100), nullable=False)
    middle_name = Column(String(100))
    phone = Column(String(20), nullable=False, unique=True, index=True)
    email = Column(String(255))
    birth_date = Column(Date, nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    
    # Relationships
    appointments = relationship("Appointment", back_populates="patient", cascade="all, delete-orphan")


class Branch(Base):
    """Филиалы клиники"""
    __tablename__ = "branch"
    
    branch_id = Column(Integer, primary_key=True, index=True)
    name = Column(String(200), nullable=False)
    address = Column(String(500), nullable=False)
    phone = Column(String(20), nullable=False)
    working_hours = Column(JSON, nullable=False)
    is_active = Column(Boolean, default=True, index=True)
    
    # Relationships
    employees = relationship("Employee", back_populates="branch")
    schedules = relationship("Schedule", back_populates="branch")
    appointments = relationship("Appointment", back_populates="branch")
    branch_services = relationship("BranchServices", back_populates="branch")
    schedule_templates = relationship("ScheduleTemplates", back_populates="branch")


class Service(Base):
    """Услуги и анализы"""
    __tablename__ = "service"
    
    service_id = Column(Integer, primary_key=True, index=True)
    code = Column(String(50), nullable=False, unique=True, index=True)
    name = Column(String(300), nullable=False)
    description = Column(Text)
    price = Column(Numeric(10, 2), nullable=False)
    duration_minutes = Column(Integer, nullable=False)
    preparation_info = Column(Text)
    is_active = Column(Boolean, default=True, index=True)
    
    # Relationships
    appointment_services = relationship("AppointmentServices", back_populates="service")
    branch_services = relationship("BranchServices", back_populates="service")


class Employee(Base):
    """Сотрудники клиники"""
    __tablename__ = "employee"
    
    employee_id = Column(Integer, primary_key=True, index=True)
    branch_id = Column(Integer, ForeignKey("branch.branch_id", ondelete="RESTRICT"), nullable=False, index=True)
    last_name = Column(String(100), nullable=False)
    first_name = Column(String(100), nullable=False)
    middle_name = Column(String(100))
    position = Column(Enum(EmployeePosition, name="employee_position"), nullable=False)
    phone = Column(String(20), nullable=False)
    email = Column(String(255))
    is_active = Column(Boolean, default=True, index=True)
    
    # Relationships
    branch = relationship("Branch", back_populates="employees")
    schedules = relationship("Schedule", back_populates="employee")


class Schedule(Base):
    """Расписание"""
    __tablename__ = "schedule"
    
    schedule_id = Column(Integer, primary_key=True, index=True)
    branch_id = Column(Integer, ForeignKey("branch.branch_id", ondelete="CASCADE"), nullable=False, index=True)
    employee_id = Column(Integer, ForeignKey("employee.employee_id", ondelete="CASCADE"), nullable=False, index=True)
    date = Column(Date, nullable=False, index=True)
    start_time = Column(Time, nullable=False)
    end_time = Column(Time, nullable=False)
    max_patients = Column(Integer, default=1)
    current_patients = Column(Integer, default=0)
    slot_status = Column(Enum(SlotStatus, name="slot_status_type"), default=SlotStatus.free, index=True)
    
    __table_args__ = (
        CheckConstraint('current_patients <= max_patients', name='check_patients_limit'),
        CheckConstraint('end_time > start_time', name='valid_time_range'),
    )
    
    # Relationships
    branch = relationship("Branch", back_populates="schedules")
    employee = relationship("Employee", back_populates="schedules")
    appointments = relationship("Appointment", back_populates="schedule")


class Appointment(Base):
    """Записи на прием"""
    __tablename__ = "appointment"
    
    appointment_id = Column(Integer, primary_key=True, index=True)
    patient_id = Column(Integer, ForeignKey("patient.patient_id", ondelete="CASCADE"), nullable=False, index=True)
    branch_id = Column(Integer, ForeignKey("branch.branch_id", ondelete="CASCADE"), nullable=False)
    schedule_id = Column(Integer, ForeignKey("schedule.schedule_id", ondelete="CASCADE"), nullable=False, index=True)
    appointment_number = Column(String(50), nullable=False, unique=True, index=True)
    appointment_date = Column(DateTime(timezone=True), server_default=func.now(), index=True)
    appointment_status = Column(
        Enum(AppointmentStatus, name="appointment_status_type"),
        default=AppointmentStatus.active,
        index=True
    )
    created_by = Column(String(50), nullable=False)
    patient_notes = Column(Text)
    confirmation_sent = Column(Boolean, default=False)
    actual_visit_time = Column(DateTime(timezone=True))
    
    # Relationships
    patient = relationship("Patient", back_populates="appointments")
    branch = relationship("Branch", back_populates="appointments")
    schedule = relationship("Schedule", back_populates="appointments")
    services = relationship("AppointmentServices", back_populates="appointment", cascade="all, delete-orphan")
    history = relationship("AppointmentHistory", back_populates="appointment", cascade="all, delete-orphan")
    notification_outbox = relationship("NotificationOutbox", back_populates="appointment", cascade="all, delete-orphan")
    notification_inbox = relationship("NotificationInbox", back_populates="appointment", cascade="all, delete-orphan")


class AppointmentServices(Base):
    """Состав услуг в записи"""
    __tablename__ = "appointment_services"
    
    appointment_id = Column(
        Integer,
        ForeignKey("appointment.appointment_id", ondelete="CASCADE"),
        primary_key=True
    )
    service_id = Column(
        Integer,
        ForeignKey("service.service_id", ondelete="RESTRICT"),
        primary_key=True
    )
    quantity = Column(Integer, default=1)
    price = Column(Numeric(10, 2), nullable=False)
    
    # Relationships
    appointment = relationship("Appointment", back_populates="services")
    service = relationship("Service", back_populates="appointment_services")


class AppointmentHistory(Base):
    """История изменений статусов записей"""
    __tablename__ = "appointment_history"
    
    history_id = Column(Integer, primary_key=True, index=True)
    appointment_id = Column(
        Integer,
        ForeignKey("appointment.appointment_id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    old_status = Column(String(50), nullable=False)
    new_status = Column(String(50), nullable=False)
    changed_by = Column(String(50), nullable=False)
    change_date = Column(DateTime(timezone=True), server_default=func.now(), index=True)
    notes = Column(Text)
    
    # Relationships
    appointment = relationship("Appointment", back_populates="history")


class BranchServices(Base):
    """Каталог услуг по филиалам"""
    __tablename__ = "branch_services"
    
    branch_id = Column(
        Integer,
        ForeignKey("branch.branch_id", ondelete="CASCADE"),
        primary_key=True,
        index=True
    )
    service_id = Column(
        Integer,
        ForeignKey("service.service_id", ondelete="CASCADE"),
        primary_key=True
    )
    is_available = Column(Boolean, default=True, index=True)
    local_price = Column(Numeric(10, 2))
    
    # Relationships
    branch = relationship("Branch", back_populates="branch_services")
    service = relationship("Service", back_populates="branch_services")


class ScheduleTemplates(Base):
    """Шаблоны расписания"""
    __tablename__ = "schedule_templates"
    
    template_id = Column(Integer, primary_key=True, index=True)
    branch_id = Column(
        Integer,
        ForeignKey("branch.branch_id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    day_of_week = Column(Integer, nullable=False)
    start_time = Column(Time, nullable=False)
    end_time = Column(Time, nullable=False)
    slot_duration = Column(Integer, nullable=False)
    max_patients_per_slot = Column(Integer, default=1)
    
    __table_args__ = (
        CheckConstraint('day_of_week BETWEEN 1 AND 7', name='valid_day_of_week'),
        CheckConstraint('end_time > start_time', name='valid_template_time_range'),
    )
    
    # Relationships
    branch = relationship("Branch", back_populates="schedule_templates")


class NotificationOutbox(Base):
    """Исходящие нотификации"""
    __tablename__ = "notification_outbox"
    
    outbox_id = Column(Integer, primary_key=True, index=True)
    appointment_id = Column(
        Integer,
        ForeignKey("appointment.appointment_id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    event_type = Column(String(500), nullable=False)
    notification_type = Column(Enum(NotificationType, name="notification_type"), nullable=False)
    recipient_phone = Column(String(15))
    recipient_email = Column(String(50))
    template_code = Column(String(50), nullable=False)
    template_params = Column(JSON)
    scheduled_at = Column(DateTime(timezone=True))
    exported_at = Column(DateTime(timezone=True))
    export_status = Column(String(20))
    
    # Relationships
    appointment = relationship("Appointment", back_populates="notification_outbox")


class NotificationInbox(Base):
    """Входящие статусы нотификаций"""
    __tablename__ = "notification_inbox"
    
    inbox_id = Column(Integer, primary_key=True, index=True)
    appointment_id = Column(
        Integer,
        ForeignKey("appointment.appointment_id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    received_at = Column(DateTime(timezone=True), server_default=func.now())
    notification_id = Column(BigInteger)
    channel = Column(String(10))
    delivery_status = Column(String(20))
    sent_at = Column(DateTime(timezone=True))
    error_code = Column(String(50))
    error_message = Column(String(4000))
    processed_at = Column(DateTime(timezone=True))
    
    # Relationships
    appointment = relationship("Appointment", back_populates="notification_inbox")

