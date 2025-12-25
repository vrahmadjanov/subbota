from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from typing import List, Optional
from datetime import datetime

from app.models import models
from app.schemas import schemas


async def get_templates(db: AsyncSession) -> List[models.NotificationTemplate]:
    result = await db.execute(select(models.NotificationTemplate))
    return result.scalars().all()


async def get_template(db: AsyncSession, template_code: str) -> Optional[models.NotificationTemplate]:
    result = await db.execute(
        select(models.NotificationTemplate).where(models.NotificationTemplate.template_code == template_code)
    )
    return result.scalar_one_or_none()


async def create_template(db: AsyncSession, template: schemas.TemplateCreate) -> models.NotificationTemplate:
    db_template = models.NotificationTemplate(**template.model_dump())
    db.add(db_template)
    await db.commit()
    await db.refresh(db_template)
    return db_template


async def get_tasks(db: AsyncSession, skip: int = 0, limit: int = 100) -> List[models.NotificationTask]:
    result = await db.execute(
        select(models.NotificationTask)
        .order_by(models.NotificationTask.scheduled_at)
        .offset(skip)
        .limit(limit)
    )
    return result.scalars().all()


async def create_task(db: AsyncSession, task: schemas.TaskCreate) -> models.NotificationTask:
    db_task = models.NotificationTask(**task.model_dump())
    db.add(db_task)
    await db.commit()
    await db.refresh(db_task)
    return db_task


async def get_task(db: AsyncSession, notification_id: int) -> Optional[models.NotificationTask]:
    result = await db.execute(select(models.NotificationTask).where(models.NotificationTask.notification_id == notification_id))
    return result.scalar_one_or_none()


async def get_task_by_idempotency_key(db: AsyncSession, idempotency_key: str) -> Optional[models.NotificationTask]:
    """Получить задачу по ключу идемпотентности"""
    result = await db.execute(
        select(models.NotificationTask)
        .where(models.NotificationTask.idempotency_key == idempotency_key)
    )
    return result.scalar_one_or_none()


async def get_template_by_code(db: AsyncSession, template_code: str) -> Optional[models.NotificationTemplate]:
    """Получить шаблон по коду"""
    return await get_template(db, template_code)


async def update_task_status(db: AsyncSession, notification_id: int, status: models.NotificationStatus) -> models.NotificationTask:
    """Обновить статус задачи"""
    task = await get_task(db, notification_id)
    if task:
        task.status = status
        await db.commit()
        await db.refresh(task)
    return task


async def create_attempt(
    db: AsyncSession,
    notification_id: int,
    attempt_no: int,
    result_status: models.AttemptResultStatus,
    error_code: str,
    error_message: str
) -> models.NotificationAttempt:
    """Создать попытку отправки"""
    db_attempt = models.NotificationAttempt(
        notification_id=notification_id,
        attempt_no=attempt_no,
        finished_at=datetime.now(),
        result_status=result_status,
        error_code=error_code,
        error_message=error_message
    )
    db.add(db_attempt)
    await db.commit()
    await db.refresh(db_attempt)
    return db_attempt


async def add_attempt(db: AsyncSession, notification_id: int, attempt: schemas.AttemptCreate) -> models.NotificationAttempt:
    db_attempt = models.NotificationAttempt(
        notification_id=notification_id,
        attempt_no=attempt.attempt_no,
        result_status=attempt.result_status,
        error_code=attempt.error_code,
        error_message=attempt.error_message,
        finished_at=attempt.finished_at
    )
    db.add(db_attempt)
    await db.commit()
    await db.refresh(db_attempt)
    return db_attempt


async def get_providers(db: AsyncSession) -> List[models.NotificationProvider]:
    result = await db.execute(select(models.NotificationProvider))
    return result.scalars().all()


async def create_provider(db: AsyncSession, provider: schemas.ProviderCreate) -> models.NotificationProvider:
    db_provider = models.NotificationProvider(**provider.model_dump())
    db.add(db_provider)
    await db.commit()
    await db.refresh(db_provider)
    return db_provider


async def get_next_attempt_number(db: AsyncSession, notification_id: int) -> int:
    """Получить номер следующей попытки для задачи"""
    result = await db.execute(
        select(func.max(models.NotificationAttempt.attempt_no))
        .where(models.NotificationAttempt.notification_id == notification_id)
    )
    max_attempt = result.scalar()
    return (max_attempt or 0) + 1


async def get_pending_tasks(db: AsyncSession, limit: int = 10) -> List[models.NotificationTask]:
    """Получить pending задачи, готовые к отправке"""
    result = await db.execute(
        select(models.NotificationTask)
        .where(
            models.NotificationTask.status == models.NotificationStatus.pending,
            models.NotificationTask.scheduled_at <= datetime.now()
        )
        .order_by(models.NotificationTask.scheduled_at)
        .limit(limit)
    )
    return result.scalars().all()

