from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.schemas import schemas
from app.crud import crud

router = APIRouter(prefix="/providers", tags=["providers"])


@router.get("/", response_model=list[schemas.ProviderResponse])
async def list_providers(db: AsyncSession = Depends(get_db)):
    return await crud.get_providers(db)


@router.post("/", response_model=schemas.ProviderResponse, status_code=201)
async def create_provider(provider: schemas.ProviderCreate, db: AsyncSession = Depends(get_db)):
    return await crud.create_provider(db, provider)

