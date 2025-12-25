"""
API роутер для отправки уведомлений
"""
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
import json
import logging

from app.core.database import get_db
from app.models import models
from app.services.email_service import send_notification_email
from app.crud import crud

router = APIRouter(prefix="/send", tags=["send"])
logger = logging.getLogger(__name__)


@router.get("/task/{task_id}/attempts")
async def get_task_attempts(
    task_id: int,
    db: AsyncSession = Depends(get_db)
):
    """
    Получить все попытки отправки для задачи
    """
    from sqlalchemy import select
    
    # Получаем задачу с попытками
    task = await crud.get_task(db, task_id)
    if not task:
        raise HTTPException(status_code=404, detail="Задача не найдена")
    
    # Получаем попытки
    result = await db.execute(
        select(models.NotificationAttempt)
        .where(models.NotificationAttempt.notification_id == task_id)
        .order_by(models.NotificationAttempt.attempt_no)
    )
    attempts = result.scalars().all()
    
    return {
        "task_id": task_id,
        "task_status": task.status.value,
        "recipient_email": task.recipient_email,
        "total_attempts": len(attempts),
        "attempts": [
            {
                "attempt_no": a.attempt_no,
                "started_at": a.started_at,
                "finished_at": a.finished_at,
                "result_status": a.result_status.value if a.result_status else None,
                "error_code": a.error_code,
                "error_message": a.error_message
            }
            for a in attempts
        ]
    }


@router.post("/test-email")
async def test_send_email(
    recipient_email: str,
    subject: str = "Тестовое письмо",
    body: str = "Это тестовое письмо из Notification Service"
):
    """
    Отправить тестовое письмо напрямую (без задачи)
    """
    from app.services.email_service import send_email
    
    logger.info(f"Отправка тестового письма на {recipient_email}")
    success, error_message = await send_email(
        recipient_email=recipient_email,
        subject=subject,
        body=body
    )
    
    return {
        "success": success,
        "recipient": recipient_email,
        "message": "Письмо отправлено" if success else "Не удалось отправить",
        "error": error_message
    }


@router.get("/test-smtp")
async def test_smtp_connection():
    """
    Проверить подключение к SMTP серверу
    """
    from app.core.config import settings
    import aiosmtplib
    
    try:
        logger.info("Тестирование SMTP подключения...")
        use_ssl = getattr(settings, 'SMTP_USE_SSL', False)
        
        # SSL контекст без проверки сертификатов
        import ssl
        ssl_context = ssl.create_default_context()
        ssl_context.check_hostname = False
        ssl_context.verify_mode = ssl.CERT_NONE
        
        async with aiosmtplib.SMTP(
            hostname=settings.SMTP_HOST,
            port=settings.SMTP_PORT,
            use_tls=use_ssl,
            start_tls=False,
            timeout=10,
            validate_certs=False,
            tls_context=ssl_context
        ) as smtp:
            logger.info(f"Подключение установлено (SSL={use_ssl})")
            
            if settings.SMTP_USE_TLS and not use_ssl:
                await smtp.starttls(validate_certs=False, tls_context=ssl_context)
                logger.info("STARTTLS успешно")
            
            await smtp.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
            logger.info("Авторизация успешна")
            
        return {
            "success": True,
            "message": "SMTP подключение работает",
            "config": {
                "host": settings.SMTP_HOST,
                "port": settings.SMTP_PORT,
                "user": settings.SMTP_USER,
                "use_tls": settings.SMTP_USE_TLS,
                "use_ssl": use_ssl
            }
        }
    except Exception as e:
        logger.error(f"Ошибка SMTP подключения: {str(e)}")
        use_ssl = getattr(settings, 'SMTP_USE_SSL', False)
        return {
            "success": False,
            "error": str(e),
            "error_type": type(e).__name__,
            "config": {
                "host": settings.SMTP_HOST,
                "port": settings.SMTP_PORT,
                "user": settings.SMTP_USER,
                "use_tls": settings.SMTP_USE_TLS,
                "use_ssl": use_ssl
            }
        }


@router.post("/task/{task_id}")
async def send_task_notification(
    task_id: int,
    db: AsyncSession = Depends(get_db)
):
    """
    Обработать и отправить уведомление по задаче
    
    - Получает задачу из БД
    - Получает шаблон
    - Отправляет email
    - Создает запись о попытке
    - Обновляет статус задачи
    """
    # Получаем задачу
    task = await crud.get_task(db, task_id)
    if not task:
        raise HTTPException(status_code=404, detail="Задача не найдена")
    
    # Проверяем что это email
    if task.channel != "email":
        raise HTTPException(
            status_code=400, 
            detail=f"Этот endpoint только для email. Задача имеет канал: {task.channel}"
        )
    
    if not task.recipient_email:
        raise HTTPException(status_code=400, detail="Email получателя не указан")
    
    # Получаем шаблон
    template = await crud.get_template(db, task.template_code)
    if not template:
        raise HTTPException(status_code=404, detail=f"Шаблон {task.template_code} не найден")
    
    if not template.is_active:
        raise HTTPException(status_code=400, detail="Шаблон неактивен")
    
    # Парсим параметры шаблона
    try:
        template_params = json.loads(task.template_params) if task.template_params else {}
    except json.JSONDecodeError:
        template_params = {}
    
    # Обновляем статус задачи на "processing"
    task.status = models.NotificationStatus.processing
    await db.commit()
    
    # Получаем номер следующей попытки
    attempt_no = await crud.get_next_attempt_number(db, task_id)
    
    # Пытаемся отправить
    success, error_message = await send_notification_email(
        recipient_email=task.recipient_email,
        subject=template.subject or "Уведомление",
        body_template=template.body_template,
        template_params=template_params
    )
    
    # Создаем запись о попытке
    attempt = models.NotificationAttempt(
        notification_id=task_id,
        attempt_no=attempt_no,
        result_status=models.AttemptResultStatus.success if success else models.AttemptResultStatus.failed,
        error_code=None if success else "SEND_FAILED",
        error_message=error_message if not success else None
    )
    db.add(attempt)
    
    # Обновляем статус задачи
    if success:
        task.status = models.NotificationStatus.sent
    else:
        # Если это 3-я неудачная попытка или больше - помечаем как failed
        if attempt_no >= 3:
            task.status = models.NotificationStatus.failed
        else:
            task.status = models.NotificationStatus.pending
    
    await db.commit()
    
    return {
        "task_id": task_id,
        "success": success,
        "attempt_no": attempt_no,
        "status": task.status.value,
        "message": "Email отправлен успешно" if success else "Не удалось отправить email",
        "error": error_message if not success else None
    }


@router.post("/process-pending")
async def process_pending_tasks(
    limit: int = 10,
    db: AsyncSession = Depends(get_db)
):
    """
    Обработать pending задачи (до scheduled_at)
    
    Берет до `limit` задач со статусом pending, у которых scheduled_at <= now,
    и отправляет их.
    """
    from datetime import datetime
    
    # Получаем pending задачи
    tasks = await crud.get_pending_tasks(db, limit=limit)
    
    results = []
    for task in tasks:
        try:
            # Пропускаем не email задачи
            if task.channel != "email":
                continue
            
            if not task.recipient_email:
                logger.warning(f"Task {task.notification_id}: нет email получателя")
                continue
            
            # Получаем шаблон
            template = await crud.get_template(db, task.template_code)
            if not template or not template.is_active:
                logger.warning(f"Task {task.notification_id}: шаблон недоступен")
                continue
            
            # Парсим параметры
            try:
                template_params = json.loads(task.template_params) if task.template_params else {}
            except json.JSONDecodeError:
                template_params = {}
            
            # Обновляем статус на processing
            task.status = models.NotificationStatus.processing
            await db.commit()
            
            # Получаем номер попытки
            attempt_no = await crud.get_next_attempt_number(db, task.notification_id)
            
            # Отправляем
            success, error_message = await send_notification_email(
                recipient_email=task.recipient_email,
                subject=template.subject or "Уведомление",
                body_template=template.body_template,
                template_params=template_params
            )
            
            # Создаем запись о попытке
            attempt = models.NotificationAttempt(
                notification_id=task.notification_id,
                attempt_no=attempt_no,
                result_status=models.AttemptResultStatus.success if success else models.AttemptResultStatus.failed,
                error_code=None if success else "SEND_FAILED",
                error_message=error_message if not success else None
            )
            db.add(attempt)
            
            # Обновляем статус задачи
            if success:
                task.status = models.NotificationStatus.sent
            else:
                if attempt_no >= 3:
                    task.status = models.NotificationStatus.failed
                else:
                    task.status = models.NotificationStatus.pending
            
            await db.commit()
            
            results.append({
                "task_id": task.notification_id,
                "success": success,
                "attempt_no": attempt_no
            })
            
        except Exception as e:
            logger.error(f"Ошибка при обработке задачи {task.notification_id}: {str(e)}")
            results.append({
                "task_id": task.notification_id,
                "success": False,
                "error": str(e)
            })
    
    return {
        "processed": len(results),
        "results": results
    }

