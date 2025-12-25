"""
API роутер для работы с расписанием
"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional
from datetime import date

from app.core.database import get_db
from app.schemas import schemas
from app.crud import crud

router = APIRouter(prefix="/schedules", tags=["schedules"])


@router.get("/", response_model=List[schemas.ScheduleResponse])
async def read_schedules(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    branch_id: Optional[int] = None,
    date_from: Optional[date] = None,
    date_to: Optional[date] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Получить список слотов расписания
    
    - **skip**: Количество записей для пропуска
    - **limit**: Максимальное количество записей
    - **branch_id**: Фильтр по филиалу
    - **date_from**: Фильтр по дате (с)
    - **date_to**: Фильтр по дате (по)
    """
    schedules = await crud.get_schedules(
        db, skip=skip, limit=limit, branch_id=branch_id,
        date_from=date_from, date_to=date_to
    )
    return schedules


@router.get("/free", response_model=List[schemas.ScheduleResponse])
async def read_free_schedules(
    branch_id: Optional[int] = None,
    date_from: Optional[date] = None,
    limit: int = Query(100, ge=1, le=500),
    db: AsyncSession = Depends(get_db)
):
    """
    Получить свободные слоты для записи
    
    - **branch_id**: Фильтр по филиалу
    - **date_from**: Дата начала поиска (по умолчанию - сегодня)
    - **limit**: Максимальное количество слотов
    """
    schedules = await crud.get_free_schedules(
        db, branch_id=branch_id, date_from=date_from, limit=limit
    )
    return schedules


@router.get("/{schedule_id}", response_model=schemas.ScheduleResponse)
async def read_schedule(
    schedule_id: int,
    db: AsyncSession = Depends(get_db)
):
    """Получить слот расписания по ID"""
    schedule = await crud.get_schedule(db, schedule_id=schedule_id)
    if schedule is None:
        raise HTTPException(status_code=404, detail="Слот расписания не найден")
    return schedule


@router.post("/", response_model=schemas.ScheduleResponse, status_code=201)
async def create_schedule(
    schedule: schemas.ScheduleCreate,
    db: AsyncSession = Depends(get_db)
):
    """Создать новый слот расписания"""
    return await crud.create_schedule(db=db, schedule=schedule)


@router.put("/{schedule_id}", response_model=schemas.ScheduleResponse)
async def update_schedule(
    schedule_id: int,
    schedule: schemas.ScheduleUpdate,
    db: AsyncSession = Depends(get_db)
):
    """Обновить слот расписания"""
    db_schedule = await crud.update_schedule(db, schedule_id=schedule_id, schedule=schedule)
    if db_schedule is None:
        raise HTTPException(status_code=404, detail="Слот расписания не найден")
    return db_schedule

