"""
API роутер для работы с услугами
"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional

from app.core.database import get_db
from app.schemas import schemas
from app.crud import crud

router = APIRouter(prefix="/services", tags=["services"])


@router.get("/", response_model=List[schemas.ServiceResponse])
async def read_services(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    is_active: Optional[bool] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Получить список услуг
    
    - **skip**: Количество записей для пропуска
    - **limit**: Максимальное количество записей
    - **is_active**: Фильтр по активности
    """
    services = await crud.get_services(db, skip=skip, limit=limit, is_active=is_active)
    return services


@router.get("/{service_id}", response_model=schemas.ServiceResponse)
async def read_service(
    service_id: int,
    db: AsyncSession = Depends(get_db)
):
    """Получить услугу по ID"""
    service = await crud.get_service(db, service_id=service_id)
    if service is None:
        raise HTTPException(status_code=404, detail="Услуга не найдена")
    return service


@router.post("/", response_model=schemas.ServiceResponse, status_code=201)
async def create_service(
    service: schemas.ServiceCreate,
    db: AsyncSession = Depends(get_db)
):
    """Создать новую услугу"""
    return await crud.create_service(db=db, service=service)


@router.put("/{service_id}", response_model=schemas.ServiceResponse)
async def update_service(
    service_id: int,
    service: schemas.ServiceUpdate,
    db: AsyncSession = Depends(get_db)
):
    """Обновить данные услуги"""
    db_service = await crud.update_service(db, service_id=service_id, service=service)
    if db_service is None:
        raise HTTPException(status_code=404, detail="Услуга не найдена")
    return db_service

