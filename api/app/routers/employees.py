"""
API роутер для работы с сотрудниками
"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional

from app.core.database import get_db
from app.schemas import schemas
from app.crud import crud

router = APIRouter(prefix="/employees", tags=["employees"])


@router.get("/", response_model=List[schemas.EmployeeResponse])
async def read_employees(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    branch_id: Optional[int] = None,
    is_active: Optional[bool] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Получить список сотрудников
    
    - **skip**: Количество записей для пропуска
    - **limit**: Максимальное количество записей
    - **branch_id**: Фильтр по филиалу
    - **is_active**: Фильтр по активности
    """
    employees = await crud.get_employees(
        db, skip=skip, limit=limit, branch_id=branch_id, is_active=is_active
    )
    return employees


@router.get("/{employee_id}", response_model=schemas.EmployeeResponse)
async def read_employee(
    employee_id: int,
    db: AsyncSession = Depends(get_db)
):
    """Получить сотрудника по ID"""
    employee = await crud.get_employee(db, employee_id=employee_id)
    if employee is None:
        raise HTTPException(status_code=404, detail="Сотрудник не найден")
    return employee


@router.post("/", response_model=schemas.EmployeeResponse, status_code=201)
async def create_employee(
    employee: schemas.EmployeeCreate,
    db: AsyncSession = Depends(get_db)
):
    """Создать нового сотрудника"""
    return await crud.create_employee(db=db, employee=employee)


@router.put("/{employee_id}", response_model=schemas.EmployeeResponse)
async def update_employee(
    employee_id: int,
    employee: schemas.EmployeeUpdate,
    db: AsyncSession = Depends(get_db)
):
    """Обновить данные сотрудника"""
    db_employee = await crud.update_employee(db, employee_id=employee_id, employee=employee)
    if db_employee is None:
        raise HTTPException(status_code=404, detail="Сотрудник не найден")
    return db_employee

