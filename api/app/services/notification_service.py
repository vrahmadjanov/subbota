"""
Сервис для интеграции с внешним сервисом уведомлений
"""
import httpx
import logging
from typing import Optional, Dict, Any
from datetime import datetime

from app.core.config import settings

logger = logging.getLogger(__name__)


async def send_appointment_notification(
    appointment_id: int,
    event_type: str,
    patient_name: str,
    patient_email: Optional[str],
    patient_phone: Optional[str],
    appointment_date: str,
    branch_name: str,
    branch_address: str,
    appointment_number: Optional[str] = None,
    template_code: str = "appt_created_email"
) -> bool:
    """
    Отправить уведомление о записи на прием
    
    Args:
        appointment_id: ID записи
        event_type: Тип события (appointment_created, appointment_cancelled и т.д.)
        patient_name: ФИО пациента
        patient_email: Email пациента
        patient_phone: Телефон пациента
        appointment_date: Дата и время приема
        branch_name: Название филиала
        branch_address: Адрес филиала
        appointment_number: Номер записи
        template_code: Код шаблона уведомления
    
    Returns:
        True если запрос успешно отправлен, False в случае ошибки
    """
    if not settings.NOTIFICATION_SERVICE_ENABLED:
        logger.info("Notification service отключен")
        return False
    
    if not patient_email and not patient_phone:
        logger.warning(f"Нет контактов для отправки уведомления (appointment_id={appointment_id})")
        return False
    
    try:
        # Формируем параметры шаблона
        template_params = {
            "patient_name": patient_name,
            "appointment_number": appointment_number or f"AP-{appointment_id:03d}",
            "appointment_date": appointment_date,
            "branch_name": branch_name,
            "branch_address": branch_address
        }
        
        # Формируем payload для notification service
        payload = {
            "appointment_id": appointment_id,
            "event_type": event_type,
            "channel": "email" if patient_email else "sms",
            "recipient_email": patient_email,
            "recipient_phone": patient_phone,
            "template_code": template_code,
            "template_params": template_params,
            "idempotency_key": f"appt-{appointment_id}-{event_type}"
        }
        
        # Отправляем запрос в notification service
        url = f"{settings.NOTIFICATION_SERVICE_URL}/api/v1/notifications/send-appointment"
        
        logger.info(f"Отправка уведомления в Notification Service: {url}")
        logger.debug(f"Payload: {payload}")
        
        async with httpx.AsyncClient(timeout=10.0) as client:
            response = await client.post(url, json=payload)
            response.raise_for_status()
            
            result = response.json()
            logger.info(f"Уведомление успешно отправлено: {result}")
            return True
            
    except httpx.HTTPError as e:
        logger.error(f"HTTP ошибка при отправке уведомления: {e}")
        return False
    except Exception as e:
        logger.error(f"Неожиданная ошибка при отправке уведомления: {e}")
        return False

