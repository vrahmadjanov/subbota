from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.schemas import schemas
from app.crud import crud

router = APIRouter(prefix="/templates", tags=["templates"])


@router.get("/", response_model=list[schemas.TemplateResponse])
async def list_templates(db: AsyncSession = Depends(get_db)):
    templates = await crud.get_templates(db)
    return templates


@router.post("/", response_model=schemas.TemplateResponse, status_code=201)
async def create_template(template: schemas.TemplateCreate, db: AsyncSession = Depends(get_db)):
    return await crud.create_template(db, template)
