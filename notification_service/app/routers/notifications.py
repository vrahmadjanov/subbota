"""
API роутер для работы с уведомлениями
"""
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from pydantic import BaseModel, EmailStr
from typing import Optional, Dict, Any
from datetime import datetime
import logging
import json

from app.core.database import get_db
from app.crud import crud
from app.models import models
from app.services.email_service import send_email

router = APIRouter(prefix="/notifications", tags=["notifications"])
logger = logging.getLogger(__name__)


class AppointmentNotificationRequest(BaseModel):
    """Запрос на отправку уведомления о записи на прием"""
    appointment_id: int
    event_type: str  # appointment_created, appointment_cancelled, etc.
    channel: str = "email"  # email или sms
    recipient_email: Optional[EmailStr] = None
    recipient_phone: Optional[str] = None
    template_code: str
    template_params: Dict[str, Any]
    idempotency_key: str


@router.post("/send-appointment")
async def send_appointment_notification(
    request: AppointmentNotificationRequest,
    db: AsyncSession = Depends(get_db)
):
    """
    Создать и отправить уведомление о записи на прием
    
    Этот endpoint вызывается из основного API сервиса
    при создании/изменении записи на прием
    """
    try:
        logger.info(f"Получен запрос на отправку уведомления: {request.idempotency_key}")
        
        # Проверяем есть ли уже такая задача (idempotency)
        existing_task = await crud.get_task_by_idempotency_key(db, request.idempotency_key)
        if existing_task:
            logger.info(f"Задача с ключом {request.idempotency_key} уже существует (id={existing_task.notification_id})")
            return {
                "success": True,
                "message": "Задача уже существует",
                "task_id": existing_task.notification_id,
                "status": existing_task.status.value
            }
        
        # Проверяем наличие получателя
        if not request.recipient_email and not request.recipient_phone:
            raise HTTPException(
                status_code=400,
                detail="Необходимо указать хотя бы один контакт (email или phone)"
            )
        
        # Получаем шаблон
        template = await crud.get_template_by_code(db, request.template_code)
        if not template:
            raise HTTPException(
                status_code=404,
                detail=f"Шаблон {request.template_code} не найден"
            )
        
        if not template.is_active:
            raise HTTPException(
                status_code=400,
                detail=f"Шаблон {request.template_code} неактивен"
            )
        
        # Создаем задачу
        task_data = {
            "scheduled_at": datetime.now(),
            "event_type": request.event_type,
            "appointment_id": request.appointment_id,
            "channel": request.channel,
            "recipient_phone": request.recipient_phone,
            "recipient_email": request.recipient_email,
            "template_code": request.template_code,
            "template_params": json.dumps(request.template_params, ensure_ascii=False),
            "idempotency_key": request.idempotency_key,
            "status": models.NotificationStatus.pending
        }
        
        task = models.NotificationTask(**task_data)
        db.add(task)
        await db.commit()
        await db.refresh(task)
        
        logger.info(f"Создана задача уведомления id={task.notification_id}")
        
        # Сразу пытаемся отправить (если канал - email)
        if request.channel == "email" and request.recipient_email:
            from app.services.email_service import send_email
            
            # Рендерим шаблон (простая замена плейсхолдеров)
            subject = template.subject
            body = template.body_template
            
            for key, value in request.template_params.items():
                placeholder = f"{{{{{key}}}}}"
                subject = subject.replace(placeholder, str(value))
                body = body.replace(placeholder, str(value))
            
            # Обновляем статус на processing
            await crud.update_task_status(db, task.notification_id, models.NotificationStatus.processing)
            
            # Отправляем
            success, error_message = await send_email(
                recipient_email=request.recipient_email,
                subject=subject,
                body=body
            )
            
            # Создаем попытку
            attempt = await crud.create_attempt(
                db=db,
                notification_id=task.notification_id,
                attempt_no=1,
                result_status=models.AttemptResultStatus.success if success else models.AttemptResultStatus.failed,
                error_code="OK" if success else "SEND_FAILED",
                error_message=error_message or "Успешно отправлено"
            )
            
            # Обновляем статус задачи
            new_status = models.NotificationStatus.sent if success else models.NotificationStatus.failed
            await crud.update_task_status(db, task.notification_id, new_status)
            
            return {
                "success": success,
                "message": "Уведомление отправлено" if success else "Не удалось отправить",
                "task_id": task.notification_id,
                "attempt_no": attempt.attempt_no,
                "status": new_status.value,
                "error": error_message
            }
        else:
            # Для SMS или других каналов - просто создаем задачу
            return {
                "success": True,
                "message": "Задача создана",
                "task_id": task.notification_id,
                "status": task.status.value
            }
            
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Ошибка при создании уведомления: {e}", exc_info=True)
        raise HTTPException(
            status_code=500,
            detail=f"Внутренняя ошибка: {str(e)}"
        )

