"""SQLAlchemy модели для Notification Service"""
from sqlalchemy import (
    Column, String, Integer, BigInteger, Boolean, DateTime, Text, ForeignKey, Enum
)
from sqlalchemy.sql import func
from sqlalchemy.orm import relationship
import enum

from app.core.database import Base


class NotificationStatus(str, enum.Enum):
    pending = "pending"
    processing = "processing"
    sent = "sent"
    failed = "failed"
    cancelled = "cancelled"


class AttemptResultStatus(str, enum.Enum):
    success = "success"
    failed = "failed"
    timeout = "timeout"
    rejected = "rejected"


class NotificationTemplate(Base):
    __tablename__ = "notificationtemplate"

    template_code = Column(String(50), primary_key=True, index=True)
    name = Column(String(100), nullable=False)
    channel = Column(String(10), nullable=False)
    subject = Column(String(200))
    body_template = Column(Text, nullable=False)
    is_active = Column(Boolean, default=True, index=True)
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())


class NotificationTask(Base):
    __tablename__ = "notificationtask"

    notification_id = Column(BigInteger, primary_key=True, index=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    scheduled_at = Column(DateTime(timezone=True), nullable=False)
    event_type = Column(String(50), nullable=False)
    appointment_id = Column(Integer, nullable=False)
    channel = Column(String(10), nullable=False)
    recipient_phone = Column(String(30))
    recipient_email = Column(String(255))
    template_code = Column(String(50), nullable=False)
    template_params = Column(Text)
    idempotency_key = Column(String(100), unique=True, index=True)
    status = Column(Enum(NotificationStatus, name="notification_status"), default=NotificationStatus.pending, index=True)

    attempts = relationship("NotificationAttempt", back_populates="task")


class NotificationAttempt(Base):
    __tablename__ = "notificationattempt"

    attempt_id = Column(BigInteger, primary_key=True, index=True)
    notification_id = Column(BigInteger, ForeignKey("notificationtask.notification_id", ondelete="CASCADE"), nullable=False, index=True)
    attempt_no = Column(Integer, nullable=False)
    started_at = Column(DateTime(timezone=True), server_default=func.now())
    finished_at = Column(DateTime(timezone=True))
    result_status = Column(Enum(AttemptResultStatus, name="attempt_result_status"))
    error_code = Column(String(50))
    error_message = Column(String(4000))

    task = relationship("NotificationTask", back_populates="attempts")


class NotificationProvider(Base):
    __tablename__ = "notificationprovider"

    provider_id = Column(Integer, primary_key=True, index=True)
    channel = Column(String(10), nullable=False)
    name = Column(String(100), nullable=False)
    token = Column(String(128), nullable=False)
    is_active = Column(Boolean, default=True, index=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())
