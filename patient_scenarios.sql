-- ============================================
-- СЦЕНАРИИ ДЛЯ ПАЦИЕНТА
-- ============================================

-- 1. РЕГИСТРАЦИЯ В СИСТЕМЕ
-- Пациент заполняет регистрационную форму на сайте
INSERT INTO Patient (last_name, first_name, middle_name, phone, email, birth_date) 
VALUES (
    'Новиков', 
    'Алексей', 
    'Дмитриевич', 
    '+7 (925) 999-88-77', 
    'novikov.alex@mail.ru', 
    '1990-08-20'
);

-- Проверяем регистрацию
SELECT 'Пациент успешно зарегистрирован. ID: ' || patient_id || ', телефон: ' || phone 
FROM Patient 
WHERE phone = '+7 (925) 999-88-77';

-- 2. АВТОРИЗАЦИЯ В СИСТЕМЕ (упрощенная - по телефону)
-- Пациент вводит телефон, система проверяет регистрацию
SELECT 
    'Добро пожаловать, ' || first_name || ' ' || last_name || '!' as welcome_message,
    patient_id,
    email,
    birth_date
FROM Patient 
WHERE phone = '+7 (925) 999-88-77';

-- 3. ПОИСК СВОБОДНЫХ СЛОТОВ ДЛЯ ЗАПИСИ
-- Пациент хочет записаться на сегодня или завтра
WITH available_slots AS (
    SELECT 
        s.schedule_id,
        b.name as branch_name,
        b.address,
        s.date,
        s.start_time,
        s.end_time,
        s.max_patients - s.current_patients as available_places,
        bs.is_available,
        COALESCE(bs.local_price, sv.price) as price
    FROM Schedule s
    JOIN Branch b ON s.branch_id = b.branch_id
    JOIN Employee e ON s.employee_id = e.employee_id
    JOIN Branch_Services bs ON b.branch_id = bs.branch_id
    JOIN Service sv ON bs.service_id = sv.service_id
    WHERE s.date BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '2 days'
        AND s.slot_status = 'free'
        AND s.current_patients < s.max_patients
        AND bs.is_available = TRUE
        AND sv.code = 'ANALYSIS_01'  -- Пациент ищет общий анализ крови
        AND b.is_active = TRUE
        AND e.is_active = TRUE
    ORDER BY s.date, s.start_time
)
SELECT 
    schedule_id,
    branch_name,
    address,
    TO_CHAR(date, 'DD.MM.YYYY') as appointment_date,
    start_time as appointment_time,
    available_places,
    price || ' руб.' as cost
FROM available_slots
LIMIT 5;

-- 4. ЗАПИСЬ НА ПРИЕМ ОНЛАЙН
-- Пациент выбирает слот schedule_id=2 (свободный слот) и услугу
DO $$
DECLARE
    v_patient_id INT := 1; -- Козлов Александр Владимирович
    v_schedule_id INT := 2; -- Выбранный свободный слот
    v_service_id INT := 1;  -- Общий анализ крови
    v_appointment_number VARCHAR(50);
    v_new_appointment_id INT;
BEGIN
    -- Генерируем уникальный номер записи
    v_appointment_number := 'AP-' || TO_CHAR(CURRENT_DATE, 'YYYYMMDD') || '-' || 
                           LPAD((SELECT COUNT(*) + 1 FROM Appointment WHERE DATE(appointment_date) = CURRENT_DATE)::TEXT, 3, '0');
    
    -- Создаем запись на прием
    INSERT INTO Appointment (
        patient_id, 
        branch_id, 
        schedule_id, 
        appointment_number, 
        appointment_status, 
        created_by, 
        patient_notes
    ) 
    SELECT 
        v_patient_id,
        s.branch_id,
        v_schedule_id,
        v_appointment_number,
        'active',
        'patient_online',
        'Запись создана через личный кабинет'
    FROM Schedule s
    WHERE s.schedule_id = v_schedule_id
    RETURNING appointment_id INTO v_new_appointment_id;
    
    -- Добавляем услуги к записи
    INSERT INTO Appointment_Services (appointment_id, service_id, quantity, price)
    SELECT 
        v_new_appointment_id,
        v_service_id,
        1,
        COALESCE(bs.local_price, sv.price)
    FROM Service sv
    LEFT JOIN Branch_Services bs ON sv.service_id = bs.service_id 
        AND bs.branch_id = (SELECT branch_id FROM Schedule WHERE schedule_id = v_schedule_id)
    WHERE sv.service_id = v_service_id;
    
    -- Отправляем "подтверждение" (в реальности здесь был бы email/SMS)
    UPDATE Appointment 
    SET confirmation_sent = TRUE
    WHERE appointment_id = v_new_appointment_id;
    
    RAISE NOTICE 'Запись успешно создана! Номер: %, ID: %', v_appointment_number, v_new_appointment_id;
END $$;

-- 5. ПОСМОТРЕТЬ СВОИ АКТИВНЫЕ ЗАПИСИ
-- Пациент заходит в личный кабинет
SELECT 
    a.appointment_number as "Номер записи",
    b.name as "Филиал",
    b.address as "Адрес",
    TO_CHAR(s.date, 'DD.MM.YYYY') as "Дата",
    s.start_time as "Время",
    a.appointment_status as "Статус",
    STRING_AGG(sv.name, ', ') as "Услуги",
    SUM(asv.price * asv.quantity) as "Стоимость",
    CASE WHEN a.confirmation_sent THEN '✓' ELSE '✗' END as "Подтверждение"
FROM Appointment a
JOIN Patient p ON a.patient_id = p.patient_id
JOIN Branch b ON a.branch_id = b.branch_id
JOIN Schedule s ON a.schedule_id = s.schedule_id
JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
JOIN Service sv ON asv.service_id = sv.service_id
WHERE p.patient_id = 1  -- ID пациента
    AND a.appointment_status = 'active'
    AND s.date >= CURRENT_DATE
GROUP BY a.appointment_id, a.appointment_number, b.name, b.address, s.date, s.start_time, a.appointment_status, a.confirmation_sent
ORDER BY s.date, s.start_time;

-- 6. ОТМЕНИТЬ ЗАПИСЬ
-- Пациент отменяет запись appointment_id=6 (только что созданную)
DO $$
DECLARE
    v_appointment_id INT := 6;
    v_patient_id INT := 1;
BEGIN
    -- Проверяем, что запись принадлежит пациенту
    IF EXISTS (
        SELECT 1 FROM Appointment 
        WHERE appointment_id = v_appointment_id 
        AND patient_id = v_patient_id
        AND appointment_status = 'active'
    ) THEN
        -- Отменяем запись
        UPDATE Appointment 
        SET 
            appointment_status = 'cancelled',
            created_by = 'patient_self'
        WHERE appointment_id = v_appointment_id;
        
        RAISE NOTICE 'Запись % успешно отменена', v_appointment_id;
    ELSE
        RAISE NOTICE 'Запись не найдена или недоступна для отмены';
    END IF;
END $$;

-- 7. ПЕРЕНОС ЗАПИСИ
-- Пациент хочет перенести запись на другой слот
DO $$
DECLARE
    v_old_appointment_id INT := 2;  -- Активная запись Морозовой
    v_new_schedule_id INT := 5;     -- Новый свободный слот (14:00-14:30)
    v_patient_id INT := 2;          -- Морозова Ирина Петровна
BEGIN
    -- Проверяем доступность нового слота
    IF EXISTS (
        SELECT 1 FROM Schedule 
        WHERE schedule_id = v_new_schedule_id 
        AND slot_status = 'free'
        AND current_patients < max_patients
    ) THEN
        -- Обновляем запись (триггер автоматически обновит счетчики в расписании)
        UPDATE Appointment 
        SET 
            schedule_id = v_new_schedule_id,
            created_by = 'patient_self',
            patient_notes = COALESCE(patient_notes, '') || ' Перенесено пациентом.'
        WHERE appointment_id = v_old_appointment_id
        AND patient_id = v_patient_id;
        
        RAISE NOTICE 'Запись успешно перенесена на новый слот ID: %', v_new_schedule_id;
        
        -- Показываем новое время
        SELECT 
            'Новое время приема: ' || 
            TO_CHAR(s.date, 'DD.MM.YYYY') || ' в ' || s.start_time as new_time
        FROM Schedule s
        WHERE s.schedule_id = v_new_schedule_id;
    ELSE
        RAISE NOTICE 'Выбранный слот недоступен';
    END IF;
END $$;

-- 8. ПОСМОТРЕТЬ ИСТОРИЮ ЗАПИСЕЙ И ЧЕКИ
-- Пациент смотрит всю историю своих визитов
WITH patient_appointments AS (
    SELECT 
        a.appointment_id,
        a.appointment_number,
        a.appointment_date as created_at,
        s.date as visit_date,
        s.start_time as visit_time,
        a.appointment_status,
        b.name as branch_name,
        a.actual_visit_time,
        a.patient_notes
    FROM Appointment a
    JOIN Patient p ON a.patient_id = p.patient_id
    JOIN Branch b ON a.branch_id = b.branch_id
    JOIN Schedule s ON a.schedule_id = s.schedule_id
    WHERE p.patient_id = 1  -- ID пациента
    ORDER BY s.date DESC, s.start_time DESC
)
SELECT 
    pa.appointment_number as "Номер",
    TO_CHAR(pa.created_at, 'DD.MM.YYYY HH24:MI') as "Создана",
    TO_CHAR(pa.visit_date, 'DD.MM.YYYY') as "Дата приема",
    pa.visit_time as "Время",
    pa.appointment_status as "Статус",
    pa.branch_name as "Филиал",
    CASE 
        WHEN pa.appointment_status = 'completed' THEN TO_CHAR(pa.actual_visit_time, 'HH24:MI')
        ELSE '-'
    END as "Факт. время",
    (SELECT STRING_AGG(sv.name || ' (' || asv.price || ' руб.)', ', ')
     FROM Appointment_Services asv
     JOIN Service sv ON asv.service_id = sv.service_id
     WHERE asv.appointment_id = pa.appointment_id) as "Услуги",
    (SELECT SUM(asv.price * asv.quantity)
     FROM Appointment_Services asv
     WHERE asv.appointment_id = pa.appointment_id) as "Сумма"
FROM patient_appointments pa;

-- 9. ПОСМОТРЕТЬ РЕКОМЕНДАЦИИ И ПОДГОТОВКУ
-- Пациент готовится к предстоящему анализу
SELECT DISTINCT
    sv.name as "Услуга",
    sv.preparation_info as "Инструкция по подготовке",
    sv.duration_minutes || ' мин.' as "Длительность",
    asv.price || ' руб.' as "Стоимость"
FROM Appointment a
JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
JOIN Service sv ON asv.service_id = sv.service_id
WHERE a.patient_id = 1
    AND a.appointment_status = 'active'
    AND a.appointment_id = 2;  -- Конкретная активная запись

-- 10. ОБНОВИТЬ КОНТАКТНЫЕ ДАННЫЕ
-- Пациент меняет email
UPDATE Patient 
SET email = 'kozlov.new@yandex.ru'
WHERE patient_id = 1
RETURNING 
    'Данные обновлены: ' || first_name || ' ' || last_name || ', email: ' || email as update_confirmation;