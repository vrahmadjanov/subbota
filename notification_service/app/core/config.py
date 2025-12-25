from pydantic_settings import BaseSettings
from typing import List


class Settings(BaseSettings):
    PROJECT_NAME: str = "Notification Service"
    API_PREFIX: str = "/api/v1"
    HOST: str = "0.0.0.0"
    PORT: int = 8889
    DATABASE_URL: str
    DEBUG: bool = True
    BACKEND_CORS_ORIGINS: List[str] = ["http://localhost:3000"]
    
    # SMTP Email Configuration
    SMTP_HOST: str = "mail.fazo.info"
    SMTP_PORT: int = 587
    SMTP_USER: str = "notificate@fazo.info"
    SMTP_PASSWORD: str = "notificate2025"
    SMTP_FROM_EMAIL: str = "notificate@fazo.info"
    SMTP_FROM_NAME: str = "Медицинская Лаборатория"
    SMTP_USE_TLS: bool = True  # STARTTLS для порта 587
    SMTP_USE_SSL: bool = False  # SSL не используется для порта 587
    # Примечание: SSL сертификаты не проверяются (для самоподписанных сертификатов)

    class Config:
        env_file = ".env"
        case_sensitive = True


settings = Settings()

