"""
Сервис для отправки email уведомлений
"""
import aiosmtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from email.utils import formataddr, formatdate, make_msgid
from typing import Optional
import logging
import ssl

from app.core.config import settings

logger = logging.getLogger(__name__)


async def send_email(
    recipient_email: str,
    subject: str,
    body: str,
    html: Optional[str] = None
) -> tuple[bool, Optional[str]]:
    """
    Отправить email через SMTP
    
    Args:
        recipient_email: Email получателя
        subject: Тема письма
        body: Текст письма (plain text)
        html: HTML версия письма (опционально)
    
    Returns:
        tuple[bool, Optional[str]]: (success, error_message)
    """
    try:
        logger.info(f"Попытка отправить email на {recipient_email}")
        logger.info(f"SMTP настройки: {settings.SMTP_HOST}:{settings.SMTP_PORT}, TLS={settings.SMTP_USE_TLS}")
        
        # Создаем сообщение
        message = MIMEMultipart("alternative")
        message["From"] = formataddr((settings.SMTP_FROM_NAME, settings.SMTP_FROM_EMAIL))
        message["To"] = recipient_email
        message["Subject"] = subject
        message["Date"] = formatdate(localtime=True)
        message["Message-ID"] = make_msgid(domain=settings.SMTP_FROM_EMAIL.split('@')[1])
        message["Reply-To"] = settings.SMTP_FROM_EMAIL
        message["X-Mailer"] = "Notification Service 1.0"
        message["X-Priority"] = "3"  # Нормальный приоритет
        
        # Добавляем текстовую версию
        text_part = MIMEText(body, "plain", "utf-8")
        message.attach(text_part)
        
        # Добавляем HTML версию, если есть
        if html:
            html_part = MIMEText(html, "html", "utf-8")
            message.attach(html_part)
        
        # Отправляем через SMTP
        logger.info(f"Подключение к SMTP серверу {settings.SMTP_HOST}:{settings.SMTP_PORT}...")
        
        # Определяем использовать ли SSL или STARTTLS
        use_ssl = getattr(settings, 'SMTP_USE_SSL', False)
        
        # Создаем SSL контекст без проверки сертификатов
        ssl_context = ssl.create_default_context()
        ssl_context.check_hostname = False
        ssl_context.verify_mode = ssl.CERT_NONE
        
        async with aiosmtplib.SMTP(
            hostname=settings.SMTP_HOST,
            port=settings.SMTP_PORT,
            use_tls=use_ssl,  # True для порта 465 (SSL сразу), False для 587
            start_tls=False,  # Отключаем автоматический STARTTLS
            timeout=30,
            validate_certs=False,  # Отключаем проверку сертификатов
            tls_context=ssl_context  # Используем наш SSL контекст
        ) as smtp:
            logger.info(f"SMTP соединение установлено (SSL={use_ssl})")
            
            # Включаем STARTTLS вручную если нужно (только для порта 587)
            if settings.SMTP_USE_TLS and not use_ssl:
                logger.info("Запуск STARTTLS...")
                await smtp.starttls(validate_certs=False, tls_context=ssl_context)
                logger.info("STARTTLS успешно")
            
            # Авторизуемся
            logger.info(f"Авторизация как {settings.SMTP_USER}...")
            await smtp.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
            logger.info("Авторизация успешна")
            
            # Отправляем письмо
            logger.info("Отправка письма...")
            await smtp.send_message(message)
            logger.info(f"Email успешно отправлен на {recipient_email}")
            
        return True, None
        
    except aiosmtplib.SMTPAuthenticationError as e:
        error_msg = f"Ошибка авторизации SMTP: {str(e)}"
        logger.error(f"{error_msg} (получатель: {recipient_email})")
        return False, error_msg
    except aiosmtplib.SMTPConnectError as e:
        error_msg = f"Не удалось подключиться к SMTP серверу: {str(e)}"
        logger.error(f"{error_msg} (получатель: {recipient_email})")
        return False, error_msg
    except aiosmtplib.SMTPException as e:
        error_msg = f"SMTP ошибка: {str(e)}"
        logger.error(f"{error_msg} (получатель: {recipient_email})")
        return False, error_msg
    except Exception as e:
        error_msg = f"Неожиданная ошибка: {type(e).__name__}: {str(e)}"
        logger.error(f"{error_msg} (получатель: {recipient_email})")
        logger.exception("Полный traceback:")
        return False, error_msg


def render_template(template_body: str, params: dict) -> str:
    """
    Рендерит шаблон, заменяя плейсхолдеры {{variable}} на значения
    
    Args:
        template_body: Тело шаблона с плейсхолдерами
        params: Словарь с параметрами для подстановки
    
    Returns:
        str: Отрендеренный текст
    """
    result = template_body
    for key, value in params.items():
        placeholder = f"{{{{{key}}}}}"
        result = result.replace(placeholder, str(value))
    return result


async def send_notification_email(
    recipient_email: str,
    subject: str,
    body_template: str,
    template_params: dict
) -> tuple[bool, Optional[str]]:
    """
    Отправить уведомление с рендерингом шаблона
    
    Args:
        recipient_email: Email получателя
        subject: Тема письма
        body_template: Шаблон письма с плейсхолдерами
        template_params: Параметры для подстановки в шаблон
    
    Returns:
        tuple[bool, Optional[str]]: (success, error_message)
    """
    # Рендерим тему
    rendered_subject = render_template(subject, template_params) if subject else "Уведомление"
    
    # Рендерим тело письма
    rendered_body = render_template(body_template, template_params)
    
    # Отправляем
    return await send_email(
        recipient_email=recipient_email,
        subject=rendered_subject,
        body=rendered_body
    )

