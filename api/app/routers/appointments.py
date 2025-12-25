"""
API роутер для работы с записями на прием
"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional

from app.core.database import get_db
from app.schemas import schemas
from app.crud import crud
from app.models.models import AppointmentStatus

router = APIRouter(prefix="/appointments", tags=["appointments"])


@router.get("/", response_model=List[schemas.AppointmentResponse])
async def read_appointments(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    patient_id: Optional[int] = None,
    branch_id: Optional[int] = None,
    status: Optional[AppointmentStatus] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Получить список записей на прием
    
    - **skip**: Количество записей для пропуска
    - **limit**: Максимальное количество записей
    - **patient_id**: Фильтр по пациенту
    - **branch_id**: Фильтр по филиалу
    - **status**: Фильтр по статусу (active, completed, cancelled, no_show)
    """
    appointments = await crud.get_appointments(
        db, skip=skip, limit=limit, patient_id=patient_id,
        branch_id=branch_id, status=status
    )
    return appointments


@router.get("/{appointment_id}", response_model=schemas.AppointmentResponse)
async def read_appointment(
    appointment_id: int,
    db: AsyncSession = Depends(get_db)
):
    """Получить запись на прием по ID"""
    appointment = await crud.get_appointment(db, appointment_id=appointment_id)
    if appointment is None:
        raise HTTPException(status_code=404, detail="Запись не найдена")
    return appointment


@router.post("/", response_model=schemas.AppointmentResponse, status_code=201)
async def create_appointment(
    appointment: schemas.AppointmentCreate,
    db: AsyncSession = Depends(get_db)
):
    """
    Создать новую запись на прием
    
    Требуется:
    - patient_id - ID пациента
    - branch_id - ID филиала
    - schedule_id - ID слота расписания
    - services - список услуг (минимум одна)
    - created_by - кто создал запись
    """
    return await crud.create_appointment(db=db, appointment=appointment)


@router.put("/{appointment_id}/status", response_model=schemas.AppointmentResponse)
async def update_appointment_status(
    appointment_id: int,
    status_update: schemas.AppointmentStatusUpdate,
    db: AsyncSession = Depends(get_db)
):
    """
    Изменить статус записи
    
    Возможные статусы:
    - active - активная запись
    - completed - завершена
    - cancelled - отменена
    - no_show - пациент не явился
    """
    appointment = await crud.update_appointment_status(
        db, appointment_id=appointment_id, status_update=status_update
    )
    if appointment is None:
        raise HTTPException(status_code=404, detail="Запись не найдена")
    return appointment

