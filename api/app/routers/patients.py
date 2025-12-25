"""
API роутер для работы с пациентами
"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional

from app.core.database import get_db
from app.schemas import schemas
from app.crud import crud

router = APIRouter(prefix="/patients", tags=["patients"])


@router.get("/", response_model=List[schemas.PatientResponse])
async def read_patients(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    phone: Optional[str] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Получить список пациентов
    
    - **skip**: Количество записей для пропуска (пагинация)
    - **limit**: Максимальное количество записей
    - **phone**: Фильтр по номеру телефона (частичное совпадение)
    """
    patients = await crud.get_patients(db, skip=skip, limit=limit, phone=phone)
    return patients


@router.get("/{patient_id}", response_model=schemas.PatientResponse)
async def read_patient(
    patient_id: int,
    db: AsyncSession = Depends(get_db)
):
    """Получить пациента по ID"""
    patient = await crud.get_patient(db, patient_id=patient_id)
    if patient is None:
        raise HTTPException(status_code=404, detail="Пациент не найден")
    return patient


@router.post("/", response_model=schemas.PatientResponse, status_code=201)
async def create_patient(
    patient: schemas.PatientCreate,
    db: AsyncSession = Depends(get_db)
):
    """Создать нового пациента"""
    return await crud.create_patient(db=db, patient=patient)


@router.put("/{patient_id}", response_model=schemas.PatientResponse)
async def update_patient(
    patient_id: int,
    patient: schemas.PatientUpdate,
    db: AsyncSession = Depends(get_db)
):
    """Обновить данные пациента"""
    db_patient = await crud.update_patient(db, patient_id=patient_id, patient=patient)
    if db_patient is None:
        raise HTTPException(status_code=404, detail="Пациент не найден")
    return db_patient


@router.delete("/{patient_id}", status_code=204)
async def delete_patient(
    patient_id: int,
    db: AsyncSession = Depends(get_db)
):
    """Удалить пациента"""
    success = await crud.delete_patient(db, patient_id=patient_id)
    if not success:
        raise HTTPException(status_code=404, detail="Пациент не найден")
    return None

