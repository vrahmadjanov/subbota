"""
Главный файл FastAPI приложения для медицинской лаборатории
"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.core.config import settings
from app.core.database import init_db
from app.routers import (
    patients,
    branches,
    services,
    employees,
    schedules,
    appointments,
)

# Создание приложения
app = FastAPI(
    title=settings.PROJECT_NAME,
    version=settings.VERSION,
    description="API для управления записями пациентов в медицинской лаборатории",
    openapi_url=f"{settings.API_V1_PREFIX}/openapi.json",
    docs_url="/docs",
    redoc_url="/redoc",
)

# Настройка CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.BACKEND_CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# События жизненного цикла приложения
@app.on_event("startup")
async def startup_event():
    """Инициализация при запуске"""
    await init_db()
    print(f"🚀 {settings.PROJECT_NAME} v{settings.VERSION} запущен!")
    print(f"📚 Документация: http://{settings.HOST}:{settings.PORT}/docs")


@app.on_event("shutdown")
async def shutdown_event():
    """Очистка при остановке"""
    print(f"👋 {settings.PROJECT_NAME} остановлен")


# Главная страница
@app.get("/", tags=["root"])
async def root():
    """Главная страница API"""
    return {
        "name": settings.PROJECT_NAME,
        "version": settings.VERSION,
        "status": "running",
        "docs": "/docs",
        "redoc": "/redoc",
        "api": settings.API_V1_PREFIX
    }


# Health check endpoint
@app.get("/health", tags=["root"])
async def health_check():
    """Проверка работоспособности API"""
    return {
        "status": "healthy",
        "service": settings.PROJECT_NAME,
        "version": settings.VERSION
    }


# Подключение роутеров
app.include_router(patients.router, prefix=settings.API_V1_PREFIX)
app.include_router(branches.router, prefix=settings.API_V1_PREFIX)
app.include_router(services.router, prefix=settings.API_V1_PREFIX)
app.include_router(employees.router, prefix=settings.API_V1_PREFIX)
app.include_router(schedules.router, prefix=settings.API_V1_PREFIX)
app.include_router(appointments.router, prefix=settings.API_V1_PREFIX)


# Обработчик ошибок
@app.exception_handler(Exception)
async def global_exception_handler(request, exc):
    """Глобальный обработчик исключений"""
    return JSONResponse(
        status_code=500,
        content={
            "error": "Internal Server Error",
            "detail": str(exc) if settings.DEBUG else "An error occurred"
        }
    )


if __name__ == "__main__":
    import uvicorn
    
    uvicorn.run(
        "app.main:app",
        host=settings.HOST,
        port=settings.PORT,
        reload=settings.RELOAD,
        log_level="info"
    )

