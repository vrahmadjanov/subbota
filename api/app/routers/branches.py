"""
API роутер для работы с филиалами
"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional

from app.core.database import get_db
from app.schemas import schemas
from app.crud import crud

router = APIRouter(prefix="/branches", tags=["branches"])


@router.get("/", response_model=List[schemas.BranchResponse])
async def read_branches(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=500),
    is_active: Optional[bool] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Получить список филиалов
    
    - **skip**: Количество записей для пропуска
    - **limit**: Максимальное количество записей
    - **is_active**: Фильтр по активности
    """
    branches = await crud.get_branches(db, skip=skip, limit=limit, is_active=is_active)
    return branches


@router.get("/{branch_id}", response_model=schemas.BranchResponse)
async def read_branch(
    branch_id: int,
    db: AsyncSession = Depends(get_db)
):
    """Получить филиал по ID"""
    branch = await crud.get_branch(db, branch_id=branch_id)
    if branch is None:
        raise HTTPException(status_code=404, detail="Филиал не найден")
    return branch


@router.post("/", response_model=schemas.BranchResponse, status_code=201)
async def create_branch(
    branch: schemas.BranchCreate,
    db: AsyncSession = Depends(get_db)
):
    """Создать новый филиал"""
    return await crud.create_branch(db=db, branch=branch)


@router.put("/{branch_id}", response_model=schemas.BranchResponse)
async def update_branch(
    branch_id: int,
    branch: schemas.BranchUpdate,
    db: AsyncSession = Depends(get_db)
):
    """Обновить данные филиала"""
    db_branch = await crud.update_branch(db, branch_id=branch_id, branch=branch)
    if db_branch is None:
        raise HTTPException(status_code=404, detail="Филиал не найден")
    return db_branch

