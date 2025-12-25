-- ============================================
-- СЦЕНАРИИ ДЛЯ ОПЕРАТОРА
-- ============================================

-- 1. АВТОРИЗАЦИЯ ОПЕРАТОРА
-- Оператор входит в систему под своим email
SELECT 
    e.employee_id,
    'Добро пожаловать, ' || e.first_name || ' ' || e.last_name || '!' as welcome_message,
    e.position,
    b.name as branch_name,
    e.phone as operator_phone
FROM Employee e
JOIN Branch b ON e.branch_id = b.branch_id
WHERE e.email = 'operator1@medlab.ru' 
    AND e.position = 'operator'
    AND e.is_active = TRUE;

-- 2. ПОИСК ПАЦИЕНТА ДЛЯ ЗАПИСИ
-- Оператор ищет пациента по телефону или ФИО
SELECT 
    patient_id,
    last_name || ' ' || first_name || ' ' || COALESCE(middle_name, '') as full_name,
    phone,
    email,
    TO_CHAR(birth_date, 'DD.MM.YYYY') as birth_date,
    TO_CHAR(created_at, 'DD.MM.YYYY') as registration_date
FROM Patient 
WHERE phone LIKE '%925%'  -- Поиск по части телефона
    OR last_name LIKE 'Ива%'  -- Поиск по фамилии
ORDER BY last_name, first_name;

-- 3. СОЗДАНИЕ НОВОЙ ЗАПИСИ ДЛЯ ПАЦИЕНТА
-- Оператор создает запись для пациента по телефону
DO $$
DECLARE
    v_operator_id INT := 2;  -- Петров Дмитрий Иванович
    v_patient_id INT := 3;   -- Никитин Михаил
    v_schedule_id INT := 4;  -- Свободный слот 11:00-11:30
    v_service_ids INT[] := ARRAY[1, 4];  -- Анализ крови + глюкоза
    v_appointment_number VARCHAR(50);
    v_new_appointment_id INT;
    v_branch_id INT;
    v_operator_name VARCHAR(200);
    v_service_price DECIMAL(10,2);
BEGIN
    -- Получаем данные оператора и филиала
    SELECT 
        e.branch_id,
        e.last_name || ' ' || e.first_name
    INTO v_branch_id, v_operator_name
    FROM Employee e
    WHERE e.employee_id = v_operator_id;
    
    -- Генерируем номер записи
    v_appointment_number := 'OP-' || TO_CHAR(CURRENT_DATE, 'YYYYMMDD') || '-' || 
                           LPAD((SELECT COUNT(*) + 1 FROM Appointment WHERE created_by LIKE 'operator%')::TEXT, 3, '0');
    
    -- Создаем запись
    INSERT INTO Appointment (
        patient_id, 
        branch_id, 
        schedule_id, 
        appointment_number, 
        appointment_status, 
        created_by, 
        patient_notes,
        confirmation_sent
    ) 
    VALUES (
        v_patient_id,
        v_branch_id,
        v_schedule_id,
        v_appointment_number,
        'active',
        'operator_' || v_operator_id,
        'Запись создана оператором ' || v_operator_name,
        TRUE
    )
    RETURNING appointment_id INTO v_new_appointment_id;
    
    -- Добавляем услуги (исправленный подзапрос с DISTINCT)
    FOR i IN 1..array_length(v_service_ids, 1) LOOP
        -- Получаем цену для услуги (используем DISTINCT или LIMIT)
        SELECT COALESCE(
            (SELECT DISTINCT local_price FROM Branch_Services 
             WHERE branch_id = v_branch_id AND service_id = v_service_ids[i]
             LIMIT 1),
            (SELECT price FROM Service WHERE service_id = v_service_ids[i])
        ) INTO v_service_price;
        
        -- Вставляем услугу
        INSERT INTO Appointment_Services (appointment_id, service_id, quantity, price)
        VALUES (v_new_appointment_id, v_service_ids[i], 1, v_service_price);
    END LOOP;
    
    RAISE NOTICE 'Запись создана успешно! Номер: %, ID: %', v_appointment_number, v_new_appointment_id;
    
    -- Показываем чек
    RAISE NOTICE '=== ЧЕК ===';
    RAISE NOTICE 'Номер записи: %', v_appointment_number;
    RAISE NOTICE 'Пациент: %', (SELECT last_name || ' ' || first_name FROM Patient WHERE patient_id = v_patient_id);
    RAISE NOTICE 'Дата приема: %', (SELECT TO_CHAR(date, 'DD.MM.YYYY') FROM Schedule WHERE schedule_id = v_schedule_id);
    RAISE NOTICE 'Время: %', (SELECT start_time FROM Schedule WHERE schedule_id = v_schedule_id);
    RAISE NOTICE 'Сумма: % руб.', (
        SELECT SUM(price) 
        FROM Appointment_Services 
        WHERE appointment_id = v_new_appointment_id
    );
END $$;

-- 4. ПРОСМОТР ЗАПИСЕЙ НА СЕГОДНЯ
-- Оператор смотрит все записи на сегодня в своем филиале
SELECT 
    a.appointment_id,
    a.appointment_number,
    p.last_name || ' ' || p.first_name as patient_name,
    p.phone,
    TO_CHAR(s.date, 'DD.MM.YYYY') as visit_date,
    s.start_time as visit_time,
    a.appointment_status,
    STRING_AGG(sv.name, ', ') as services,
    SUM(asv.price * asv.quantity) as total_amount,
    a.confirmation_sent,
    a.patient_notes
FROM Appointment a
JOIN Patient p ON a.patient_id = p.patient_id
JOIN Branch b ON a.branch_id = b.branch_id
JOIN Schedule s ON a.schedule_id = s.schedule_id
JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
JOIN Service sv ON asv.service_id = sv.service_id
JOIN Employee e ON e.branch_id = b.branch_id AND e.position = 'operator'
WHERE s.date = CURRENT_DATE
    AND e.employee_id = 2  -- Текущий оператор
    AND a.appointment_status IN ('active', 'completed')
GROUP BY a.appointment_id, p.last_name, p.first_name, p.phone, s.date, s.start_time, 
         a.appointment_status, a.confirmation_sent, a.patient_notes
ORDER BY s.start_time;

-- 5. ОТМЕТКА О ПРИБЫТИИ ПАЦИЕНТА
-- Пациент пришел в филиал, оператор отмечает его прибытие
UPDATE Appointment 
SET 
    appointment_status = 'completed',
    actual_visit_time = CURRENT_TIMESTAMP,
    patient_notes = COALESCE(patient_notes, '') || ' Пациент прибыл вовремя.'
WHERE appointment_id = 1  -- Запись Козлова
RETURNING 
    appointment_number,
    'Пациент отмечен как прибывший в ' || TO_CHAR(CURRENT_TIMESTAMP, 'HH24:MI') as status;

-- 6. ОТМЕНА ЗАПИСИ ПО ПРОСЬБЕ ПАЦИЕНТА
-- Пациент звонит и просит отменить запись
UPDATE Appointment 
SET 
    appointment_status = 'cancelled',
    created_by = 'operator_2',
    patient_notes = COALESCE(patient_notes, '') || ' Отменено по телефону оператором.'
WHERE appointment_id = 6  -- Новая запись, которую создали ранее
RETURNING 
    appointment_number,
    patient_id,
    'Запись отменена' as status;

-- Показываем историю изменений этой записи
SELECT 
    ah.change_date,
    ah.old_status,
    ah.new_status,
    ah.changed_by,
    ah.notes
FROM Appointment_History ah
WHERE ah.appointment_id = 6
ORDER BY ah.change_date DESC;

-- 7. ПЕРЕНОС ЗАПИСИ ПО ПРОСЬБЕ ПАЦИЕНТА
-- Пациент просит перенести запись на другое время
DO $$
DECLARE
    v_old_appointment_id INT := 4;  -- Запись Орловой
    v_new_schedule_id INT := 11;    -- Новый слот (послезавтра 16:00-16:30)
    v_operator_id INT := 2;
    v_new_date DATE;
    v_new_time TIME;
    v_slot_available BOOLEAN;
BEGIN
    -- Проверяем доступность нового слота
    SELECT EXISTS (
        SELECT 1 FROM Schedule 
        WHERE schedule_id = v_new_schedule_id 
        AND slot_status = 'free'
        AND current_patients < max_patients
    ) INTO v_slot_available;
    
    IF v_slot_available THEN
        -- Получаем данные нового слота
        SELECT date, start_time INTO v_new_date, v_new_time
        FROM Schedule 
        WHERE schedule_id = v_new_schedule_id;
        
        -- Переносим запись
        UPDATE Appointment 
        SET 
            schedule_id = v_new_schedule_id,
            created_by = 'operator_' || v_operator_id,
            patient_notes = COALESCE(patient_notes, '') || ' Перенесено оператором по просьбе пациента.'
        WHERE appointment_id = v_old_appointment_id;
        
        RAISE NOTICE 'Запись успешно перенесена!';
        RAISE NOTICE 'Новое время: % в %', TO_CHAR(v_new_date, 'DD.MM.YYYY'), v_new_time;
    ELSE
        RAISE NOTICE 'Выбранный слот недоступен!';
    END IF;
END $$;

-- 8. СОЗДАНИЕ РАСПИСАНИЯ НА ЗАВТРА
-- Оператор создает слоты на завтрашний день
DO $$
DECLARE
    v_start_time TIME := '09:00';
    v_end_time TIME := '18:00';
    v_current_time TIME;
BEGIN
    v_current_time := v_start_time;
    
    WHILE v_current_time < v_end_time LOOP
        INSERT INTO Schedule (branch_id, employee_id, date, start_time, end_time, max_patients)
        VALUES (
            1,  -- Центральный филиал
            3,  -- Сидорова Елена (лаборант)
            CURRENT_DATE + INTERVAL '1 day',
            v_current_time,
            v_current_time + INTERVAL '30 minutes',
            2
        )
        ON CONFLICT DO NOTHING;
        
        v_current_time := v_current_time + INTERVAL '30 minutes';
    END LOOP;
    
    RAISE NOTICE 'Расписание на завтра создано';
END $$;

-- Показываем созданные слоты
SELECT 
    schedule_id,
    TO_CHAR(date, 'DD.MM.YYYY') as date,
    start_time,
    end_time,
    max_patients,
    slot_status
FROM Schedule 
WHERE date = CURRENT_DATE + INTERVAL '1 day'
    AND branch_id = 1
    AND employee_id = 3
ORDER BY start_time;

-- 9. ПОИСК СВОБОДНЫХ СЛОТОВ ДЛЯ ПАЦИЕНТА
-- Оператор помогает пациенту выбрать удобное время
SELECT 
    s.schedule_id,
    b.name as branch_name,
    TO_CHAR(s.date, 'DD.MM.YYYY') as date,
    s.start_time,
    s.end_time,
    s.max_patients - s.current_patients as free_slots,
    e.last_name || ' ' || e.first_name as employee_name,
    e.position
FROM Schedule s
JOIN Branch b ON s.branch_id = b.branch_id
JOIN Employee e ON s.employee_id = e.employee_id
WHERE s.date BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '3 days'
    AND s.slot_status = 'free'
    AND s.current_patients < s.max_patients
    AND b.is_active = TRUE
    AND e.is_active = TRUE
    AND EXISTS (
        SELECT 1 FROM Branch_Services bs
        JOIN Service sv ON bs.service_id = sv.service_id
        WHERE bs.branch_id = b.branch_id
        AND bs.is_available = TRUE
        AND sv.code IN ('ANALYSIS_01', 'ANALYSIS_03')
    )
ORDER BY s.date, s.start_time
LIMIT 10;

-- 10. ФОРМИРОВАНИЕ ОТЧЕТА ПО ЗАПИСЯМ ЗА ДЕНЬ
-- В конце дня оператор формирует отчет
SELECT 
    TO_CHAR(s.date, 'DD.MM.YYYY') as report_date,
    b.name as branch_name,
    COUNT(DISTINCT a.appointment_id) as total_appointments,
    COUNT(DISTINCT CASE WHEN a.appointment_status = 'completed' THEN a.appointment_id END) as completed,
    COUNT(DISTINCT CASE WHEN a.appointment_status = 'cancelled' THEN a.appointment_id END) as cancelled,
    COUNT(DISTINCT CASE WHEN a.appointment_status = 'no_show' THEN a.appointment_id END) as no_show,
    COUNT(DISTINCT a.patient_id) as unique_patients,
    COALESCE(SUM(asv.price * asv.quantity), 0) as total_revenue
FROM Appointment a
JOIN Branch b ON a.branch_id = b.branch_id
JOIN Schedule s ON a.schedule_id = s.schedule_id
LEFT JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
WHERE s.date = CURRENT_DATE
    AND b.branch_id = 1  -- Центральный филиал
GROUP BY s.date, b.name;

-- 11. РЕГИСТРАЦИЯ НОВОГО ПАЦИЕНТА ЧЕРЕЗ ОПЕРАТОРА
-- Кто-то звонит впервые, оператор регистрирует пациента и сразу записывает
DO $$
DECLARE
    v_new_patient_id INT;
    v_appointment_number VARCHAR(50);
    v_appointment_id INT;
    v_service_price_1 DECIMAL(10,2);
    v_service_price_2 DECIMAL(10,2);
BEGIN
    -- Регистрируем нового пациента
    INSERT INTO Patient (last_name, first_name, middle_name, phone, email, birth_date) 
    VALUES (
        'Соколов', 
        'Андрей', 
        'Викторович', 
        '+7 (926) 111-22-33', 
        'sokolov.a@mail.ru', 
        '1987-04-12'
    )
    RETURNING patient_id INTO v_new_patient_id;
    
    RAISE NOTICE 'Новый пациент зарегистрирован. ID: %', v_new_patient_id;
    
    -- Сразу создаем запись на прием
    v_appointment_number := 'NEW-' || TO_CHAR(CURRENT_DATE, 'YYYYMMDD') || '-' || 
                           LPAD((SELECT COUNT(*) + 1 FROM Appointment WHERE created_by LIKE 'operator%')::TEXT, 3, '0');
    
    INSERT INTO Appointment (
        patient_id, 
        branch_id, 
        schedule_id, 
        appointment_number, 
        appointment_status, 
        created_by, 
        patient_notes,
        confirmation_sent
    ) 
    VALUES (
        v_new_patient_id,
        1,  -- Центральный филиал
        5,  -- Свободный слот 14:00-14:30
        v_appointment_number,
        'active',
        'operator_2',
        'Пациент зарегистрирован по телефону',
        TRUE
    )
    RETURNING appointment_id INTO v_appointment_id;
    
    -- Получаем цены для услуг
    SELECT COALESCE(
        (SELECT DISTINCT local_price FROM Branch_Services WHERE branch_id = 1 AND service_id = 1 LIMIT 1),
        (SELECT price FROM Service WHERE service_id = 1)
    ) INTO v_service_price_1;
    
    SELECT COALESCE(
        (SELECT DISTINCT local_price FROM Branch_Services WHERE branch_id = 1 AND service_id = 4 LIMIT 1),
        (SELECT price FROM Service WHERE service_id = 4)
    ) INTO v_service_price_2;
    
    -- Добавляем стандартный набор услуг для первого визита
    INSERT INTO Appointment_Services (appointment_id, service_id, quantity, price)
    VALUES 
        (v_appointment_id, 1, 1, v_service_price_1),  -- Общий анализ крови
        (v_appointment_id, 4, 1, v_service_price_2);  -- Глюкоза крови
    
    RAISE NOTICE 'Запись создана. Номер: %, ID: %', v_appointment_number, v_appointment_id;
    RAISE NOTICE 'Сумма к оплате: % руб.', v_service_price_1 + v_service_price_2;
END $$;

-- 12. ПОИСК ПАЦИЕНТА С ПРОСРОЧЕННЫМИ ЗАПИСЯМИ
-- Оператор ищет пациентов, которые не явились на прием
SELECT 
    a.appointment_id,
    a.appointment_number,
    p.last_name || ' ' || p.first_name as patient_name,
    p.phone,
    TO_CHAR(s.date, 'DD.MM.YYYY') as missed_date,
    s.start_time as missed_time,
    a.appointment_status,
    a.patient_notes,
    (SELECT STRING_AGG(sv.name, ', ') 
     FROM Appointment_Services asv
     JOIN Service sv ON asv.service_id = sv.service_id
     WHERE asv.appointment_id = a.appointment_id) as services
FROM Appointment a
JOIN Patient p ON a.patient_id = p.patient_id
JOIN Schedule s ON a.schedule_id = s.schedule_id
WHERE a.appointment_status = 'no_show'
    AND s.date >= CURRENT_DATE - INTERVAL '7 days'
ORDER BY s.date DESC;

-- 13. ИЗМЕНЕНИЕ СОСТАВА УСЛУГ В ЗАПИСИ
-- Пациент позвонил и хочет добавить еще одну услугу
DO $$
DECLARE
    v_service_price DECIMAL(10,2);
BEGIN
    -- Получаем цену для услуги
    SELECT COALESCE(
        (SELECT DISTINCT local_price FROM Branch_Services 
         WHERE branch_id = (SELECT branch_id FROM Appointment WHERE appointment_id = 2) 
         AND service_id = 3
         LIMIT 1),
        (SELECT price FROM Service WHERE service_id = 3)
    ) INTO v_service_price;
    
    -- Добавляем услугу, если ее еще нет
    INSERT INTO Appointment_Services (appointment_id, service_id, quantity, price)
    VALUES (2, 3, 1, v_service_price)
    ON CONFLICT (appointment_id, service_id) DO NOTHING;
    
    RAISE NOTICE 'Услуга добавлена. Цена: % руб.', v_service_price;
END $$;

-- Показываем обновленный состав услуг
SELECT 
    a.appointment_number,
    sv.name as service,
    asv.quantity,
    asv.price || ' руб.' as price_per_unit,
    (asv.quantity * asv.price) || ' руб.' as total
FROM Appointment a
JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
JOIN Service sv ON asv.service_id = sv.service_id
WHERE a.appointment_id = 2
ORDER BY sv.name;

-- 14. ОБНОВЛЕНИЕ СТАТУСА "ПАЦИЕНТ НЕ ЯВИЛСЯ"
-- В конце приема отмечаем неявившихся пациентов
UPDATE Appointment a
SET 
    appointment_status = 'no_show',
    patient_notes = COALESCE(a.patient_notes, '') || ' Пациент не явился, отметка в ' || TO_CHAR(CURRENT_TIMESTAMP, 'HH24:MI')
FROM Schedule s
WHERE a.schedule_id = s.schedule_id
    AND s.date = CURRENT_DATE
    AND s.start_time < CURRENT_TIME - INTERVAL '30 minutes'
    AND a.appointment_status = 'active'
RETURNING 
    a.appointment_number,
    'Отмечено как неявившийся' as status;

-- 15. ЭКСПОРТ ДАННЫХ ДЛЯ СМС-РАССЫЛКИ
-- Подготовка данных для отправки напоминаний на завтра
SELECT 
    p.phone,
    'Уважаемый(ая) ' || p.first_name || ', напоминаем о записи ' || 
    TO_CHAR(s.date, 'DD.MM.YYYY') || ' в ' || s.start_time || 
    ' в филиале ' || b.name || '. Адрес: ' || b.address || 
    '. Телефон для справок: ' || b.phone as sms_text
FROM Appointment a
JOIN Patient p ON a.patient_id = p.patient_id
JOIN Branch b ON a.branch_id = b.branch_id
JOIN Schedule s ON a.schedule_id = s.schedule_id
WHERE s.date = CURRENT_DATE + INTERVAL '1 day'
    AND a.appointment_status = 'active'
    AND a.confirmation_sent = TRUE;