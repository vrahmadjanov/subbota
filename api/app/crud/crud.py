"""
CRUD операции для работы с базой данных
"""
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, and_, func
from sqlalchemy.orm import selectinload
from typing import List, Optional
from datetime import date, datetime

from app.models import models
from app.schemas import schemas


# ============================================
# Patient CRUD
# ============================================

async def get_patient(db: AsyncSession, patient_id: int) -> Optional[models.Patient]:
    """Получить пациента по ID"""
    result = await db.execute(
        select(models.Patient).where(models.Patient.patient_id == patient_id)
    )
    return result.scalar_one_or_none()


async def get_patients(
    db: AsyncSession,
    skip: int = 0,
    limit: int = 100,
    phone: Optional[str] = None
) -> List[models.Patient]:
    """Получить список пациентов"""
    query = select(models.Patient)
    
    if phone:
        query = query.where(models.Patient.phone.contains(phone))
    
    query = query.offset(skip).limit(limit)
    result = await db.execute(query)
    return list(result.scalars().all())


async def create_patient(
    db: AsyncSession,
    patient: schemas.PatientCreate
) -> models.Patient:
    """Создать нового пациента"""
    db_patient = models.Patient(**patient.model_dump())
    db.add(db_patient)
    await db.commit()
    await db.refresh(db_patient)
    return db_patient


async def update_patient(
    db: AsyncSession,
    patient_id: int,
    patient: schemas.PatientUpdate
) -> Optional[models.Patient]:
    """Обновить пациента"""
    db_patient = await get_patient(db, patient_id)
    if not db_patient:
        return None
    
    update_data = patient.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_patient, key, value)
    
    await db.commit()
    await db.refresh(db_patient)
    return db_patient


async def delete_patient(db: AsyncSession, patient_id: int) -> bool:
    """Удалить пациента"""
    db_patient = await get_patient(db, patient_id)
    if not db_patient:
        return False
    
    await db.delete(db_patient)
    await db.commit()
    return True


# ============================================
# Branch CRUD
# ============================================

async def get_branch(db: AsyncSession, branch_id: int) -> Optional[models.Branch]:
    """Получить филиал по ID"""
    result = await db.execute(
        select(models.Branch).where(models.Branch.branch_id == branch_id)
    )
    return result.scalar_one_or_none()


async def get_branches(
    db: AsyncSession,
    skip: int = 0,
    limit: int = 100,
    is_active: Optional[bool] = None
) -> List[models.Branch]:
    """Получить список филиалов"""
    query = select(models.Branch)
    
    if is_active is not None:
        query = query.where(models.Branch.is_active == is_active)
    
    query = query.offset(skip).limit(limit)
    result = await db.execute(query)
    return list(result.scalars().all())


async def create_branch(
    db: AsyncSession,
    branch: schemas.BranchCreate
) -> models.Branch:
    """Создать новый филиал"""
    db_branch = models.Branch(**branch.model_dump())
    db.add(db_branch)
    await db.commit()
    await db.refresh(db_branch)
    return db_branch


async def update_branch(
    db: AsyncSession,
    branch_id: int,
    branch: schemas.BranchUpdate
) -> Optional[models.Branch]:
    """Обновить филиал"""
    db_branch = await get_branch(db, branch_id)
    if not db_branch:
        return None
    
    update_data = branch.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_branch, key, value)
    
    await db.commit()
    await db.refresh(db_branch)
    return db_branch


# ============================================
# Service CRUD
# ============================================

async def get_service(db: AsyncSession, service_id: int) -> Optional[models.Service]:
    """Получить услугу по ID"""
    result = await db.execute(
        select(models.Service).where(models.Service.service_id == service_id)
    )
    return result.scalar_one_or_none()


async def get_services(
    db: AsyncSession,
    skip: int = 0,
    limit: int = 100,
    is_active: Optional[bool] = None
) -> List[models.Service]:
    """Получить список услуг"""
    query = select(models.Service)
    
    if is_active is not None:
        query = query.where(models.Service.is_active == is_active)
    
    query = query.offset(skip).limit(limit)
    result = await db.execute(query)
    return list(result.scalars().all())


async def create_service(
    db: AsyncSession,
    service: schemas.ServiceCreate
) -> models.Service:
    """Создать новую услугу"""
    db_service = models.Service(**service.model_dump())
    db.add(db_service)
    await db.commit()
    await db.refresh(db_service)
    return db_service


async def update_service(
    db: AsyncSession,
    service_id: int,
    service: schemas.ServiceUpdate
) -> Optional[models.Service]:
    """Обновить услугу"""
    db_service = await get_service(db, service_id)
    if not db_service:
        return None
    
    update_data = service.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_service, key, value)
    
    await db.commit()
    await db.refresh(db_service)
    return db_service


# ============================================
# Employee CRUD
# ============================================

async def get_employee(db: AsyncSession, employee_id: int) -> Optional[models.Employee]:
    """Получить сотрудника по ID"""
    result = await db.execute(
        select(models.Employee).where(models.Employee.employee_id == employee_id)
    )
    return result.scalar_one_or_none()


async def get_employees(
    db: AsyncSession,
    skip: int = 0,
    limit: int = 100,
    branch_id: Optional[int] = None,
    is_active: Optional[bool] = None
) -> List[models.Employee]:
    """Получить список сотрудников"""
    query = select(models.Employee)
    
    if branch_id is not None:
        query = query.where(models.Employee.branch_id == branch_id)
    if is_active is not None:
        query = query.where(models.Employee.is_active == is_active)
    
    query = query.offset(skip).limit(limit)
    result = await db.execute(query)
    return list(result.scalars().all())


async def create_employee(
    db: AsyncSession,
    employee: schemas.EmployeeCreate
) -> models.Employee:
    """Создать нового сотрудника"""
    db_employee = models.Employee(**employee.model_dump())
    db.add(db_employee)
    await db.commit()
    await db.refresh(db_employee)
    return db_employee


async def update_employee(
    db: AsyncSession,
    employee_id: int,
    employee: schemas.EmployeeUpdate
) -> Optional[models.Employee]:
    """Обновить сотрудника"""
    db_employee = await get_employee(db, employee_id)
    if not db_employee:
        return None
    
    update_data = employee.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_employee, key, value)
    
    await db.commit()
    await db.refresh(db_employee)
    return db_employee


# ============================================
# Schedule CRUD
# ============================================

async def get_schedule(db: AsyncSession, schedule_id: int) -> Optional[models.Schedule]:
    """Получить слот расписания по ID"""
    result = await db.execute(
        select(models.Schedule).where(models.Schedule.schedule_id == schedule_id)
    )
    return result.scalar_one_or_none()


async def get_schedules(
    db: AsyncSession,
    skip: int = 0,
    limit: int = 100,
    branch_id: Optional[int] = None,
    date_from: Optional[date] = None,
    date_to: Optional[date] = None
) -> List[models.Schedule]:
    """Получить список слотов расписания"""
    query = select(models.Schedule)
    
    if branch_id is not None:
        query = query.where(models.Schedule.branch_id == branch_id)
    if date_from:
        query = query.where(models.Schedule.date >= date_from)
    if date_to:
        query = query.where(models.Schedule.date <= date_to)
    
    query = query.order_by(models.Schedule.date, models.Schedule.start_time)
    query = query.offset(skip).limit(limit)
    result = await db.execute(query)
    return list(result.scalars().all())


async def get_free_schedules(
    db: AsyncSession,
    branch_id: Optional[int] = None,
    date_from: Optional[date] = None,
    limit: int = 100
) -> List[models.Schedule]:
    """Получить свободные слоты"""
    query = select(models.Schedule).where(
        and_(
            models.Schedule.slot_status == models.SlotStatus.free,
            models.Schedule.current_patients < models.Schedule.max_patients
        )
    )
    
    if branch_id is not None:
        query = query.where(models.Schedule.branch_id == branch_id)
    if date_from:
        query = query.where(models.Schedule.date >= date_from)
    else:
        query = query.where(models.Schedule.date >= date.today())
    
    query = query.order_by(models.Schedule.date, models.Schedule.start_time)
    query = query.limit(limit)
    result = await db.execute(query)
    return list(result.scalars().all())


async def create_schedule(
    db: AsyncSession,
    schedule: schemas.ScheduleCreate
) -> models.Schedule:
    """Создать новый слот расписания"""
    db_schedule = models.Schedule(**schedule.model_dump())
    db.add(db_schedule)
    await db.commit()
    await db.refresh(db_schedule)
    return db_schedule


async def update_schedule(
    db: AsyncSession,
    schedule_id: int,
    schedule: schemas.ScheduleUpdate
) -> Optional[models.Schedule]:
    """Обновить слот расписания"""
    db_schedule = await get_schedule(db, schedule_id)
    if not db_schedule:
        return None
    
    update_data = schedule.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_schedule, key, value)
    
    await db.commit()
    await db.refresh(db_schedule)
    return db_schedule


# ============================================
# Appointment CRUD
# ============================================

async def get_appointment(
    db: AsyncSession,
    appointment_id: int
) -> Optional[models.Appointment]:
    """Получить запись на прием по ID"""
    result = await db.execute(
        select(models.Appointment)
        .options(selectinload(models.Appointment.services))
        .where(models.Appointment.appointment_id == appointment_id)
    )
    return result.scalar_one_or_none()


async def get_appointments(
    db: AsyncSession,
    skip: int = 0,
    limit: int = 100,
    patient_id: Optional[int] = None,
    branch_id: Optional[int] = None,
    status: Optional[models.AppointmentStatus] = None
) -> List[models.Appointment]:
    """Получить список записей"""
    query = select(models.Appointment).options(
        selectinload(models.Appointment.services)
    )
    
    if patient_id is not None:
        query = query.where(models.Appointment.patient_id == patient_id)
    if branch_id is not None:
        query = query.where(models.Appointment.branch_id == branch_id)
    if status is not None:
        query = query.where(models.Appointment.appointment_status == status)
    
    query = query.order_by(models.Appointment.appointment_date.desc())
    query = query.offset(skip).limit(limit)
    result = await db.execute(query)
    return list(result.scalars().all())


async def create_appointment(
    db: AsyncSession,
    appointment: schemas.AppointmentCreate
) -> models.Appointment:
    """Создать новую запись на прием"""
    # Генерируем номер записи
    now = datetime.now()
    appointment_number = f"AP-{now.strftime('%Y%m%d')}-{now.strftime('%H%M%S')}"
    
    # Создаем запись
    appointment_data = appointment.model_dump(exclude={'services'})
    db_appointment = models.Appointment(
        **appointment_data,
        appointment_number=appointment_number
    )
    db.add(db_appointment)
    await db.flush()  # Получаем ID записи
    
    # Добавляем услуги
    for service in appointment.services:
        db_service = models.AppointmentServices(
            appointment_id=db_appointment.appointment_id,
            **service.model_dump()
        )
        db.add(db_service)
    
    await db.commit()
    await db.refresh(db_appointment)
    
    # Загружаем связанные данные
    result = await db.execute(
        select(models.Appointment)
        .options(
            selectinload(models.Appointment.services),
            selectinload(models.Appointment.patient),
            selectinload(models.Appointment.branch),
            selectinload(models.Appointment.schedule)
        )
        .where(models.Appointment.appointment_id == db_appointment.appointment_id)
    )
    db_appointment = result.scalar_one()
    
    # Отправляем уведомление о создании записи
    try:
        from app.services.notification_service import send_appointment_notification
        
        # Формируем дату и время приема
        if db_appointment.schedule:
            schedule_date = db_appointment.schedule.date.strftime('%d.%m.%Y')
            schedule_time = db_appointment.schedule.start_time.strftime('%H:%M')
            appointment_datetime = f"{schedule_date} в {schedule_time}"
        else:
            appointment_datetime = "не указано"
        
        # Формируем ФИО пациента
        patient = db_appointment.patient
        patient_name = f"{patient.last_name} {patient.first_name}"
        if patient.middle_name:
            patient_name += f" {patient.middle_name}"
        
        # Отправляем уведомление (в фоне, не блокируем создание записи)
        import asyncio
        asyncio.create_task(
            send_appointment_notification(
                appointment_id=db_appointment.appointment_id,
                event_type="appointment_created",
                patient_name=patient_name,
                patient_email=patient.email,
                patient_phone=patient.phone,
                appointment_date=appointment_datetime,
                branch_name=db_appointment.branch.name,
                branch_address=db_appointment.branch.address,
                appointment_number=appointment_number,
                template_code="appt_created_email"
            )
        )
    except Exception as e:
        # Не прерываем создание записи если уведомление не отправлено
        import logging
        logger = logging.getLogger(__name__)
        logger.error(f"Ошибка при отправке уведомления для appointment_id={db_appointment.appointment_id}: {e}")
    
    return db_appointment


async def update_appointment_status(
    db: AsyncSession,
    appointment_id: int,
    status_update: schemas.AppointmentStatusUpdate
) -> Optional[models.Appointment]:
    """Обновить статус записи"""
    db_appointment = await get_appointment(db, appointment_id)
    if not db_appointment:
        return None
    
    old_status = db_appointment.appointment_status
    db_appointment.appointment_status = status_update.status
    
    # Если статус изменился, создаем запись в истории
    if old_status != status_update.status:
        db_history = models.AppointmentHistory(
            appointment_id=appointment_id,
            old_status=old_status.value,
            new_status=status_update.status.value,
            changed_by=status_update.changed_by,
            notes=status_update.notes
        )
        db.add(db_history)
    
    await db.commit()
    await db.refresh(db_appointment)
    return db_appointment

