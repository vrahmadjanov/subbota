from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.schemas import schemas
from app.crud import crud

router = APIRouter(prefix="/tasks", tags=["tasks"])


@router.get("/", response_model=list[schemas.TaskResponse])
async def list_tasks(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1),
    db: AsyncSession = Depends(get_db)
):
    return await crud.get_tasks(db, skip=skip, limit=limit)


@router.post("/", response_model=schemas.TaskResponse, status_code=201)
async def create_task(task: schemas.TaskCreate, db: AsyncSession = Depends(get_db)):
    return await crud.create_task(db, task)


@router.post("/{notification_id}/attempts", response_model=schemas.AttemptResponse, status_code=201)
async def add_attempt(
    notification_id: int,
    attempt: schemas.AttemptCreate,
    db: AsyncSession = Depends(get_db)
):
    task = await crud.get_task(db, notification_id)
    if not task:
        raise HTTPException(status_code=404, detail="Notification task not found")
    return await crud.add_attempt(db, notification_id, attempt)

