-- ============================================
-- СЦЕНАРИИ ДЛЯ АДМИНИСТРАТОРА ФИЛИАЛА
-- ============================================

-- 1. АВТОРИЗАЦИЯ И ПРОСМОТР ДАННЫХ ФИЛИАЛА
-- Администратор входит в систему
SELECT 
    e.employee_id,
    'Администратор: ' || e.last_name || ' ' || e.first_name || ' ' || COALESCE(e.middle_name, '') as admin_name,
    e.position,
    b.name as branch_name,
    b.address as branch_address,
    b.phone as branch_phone,
    e.email,
    e.phone as admin_phone
FROM Employee e
JOIN Branch b ON e.branch_id = b.branch_id
WHERE e.email = 'admin@medlab.ru' 
    AND e.position = 'admin'
    AND e.is_active = TRUE;

-- 2. ПРОСМОТР ВСЕХ СОТРУДНИКОВ ФИЛИАЛА
SELECT 
    e.employee_id,
    e.last_name || ' ' || e.first_name || ' ' || COALESCE(e.middle_name, '') as full_name,
    e.position,
    e.phone,
    e.email,
    e.is_active,
    CASE 
        WHEN e.is_active THEN 'Активен'
        ELSE 'Неактивен'
    END as status,
    TO_CHAR((SELECT COUNT(*) FROM Appointment a 
             JOIN Schedule s ON a.schedule_id = s.schedule_id 
             WHERE s.employee_id = e.employee_id 
             AND s.date >= CURRENT_DATE - INTERVAL '30 days'), '999') as appointments_last_30_days
FROM Employee e
WHERE e.branch_id = 1  -- Центральный филиал
ORDER BY 
    CASE e.position 
        WHEN 'admin' THEN 1
        WHEN 'operator' THEN 2
        WHEN 'lab_assistant' THEN 3
        ELSE 4
    END,
    e.last_name;

-- 3. ДОБАВЛЕНИЕ НОВОГО СОТРУДНИКА
-- Администратор нанимает нового лаборанта
DO $$
DECLARE
    v_new_employee_id INT;
BEGIN
    INSERT INTO Employee (
        branch_id, 
        last_name, 
        first_name, 
        middle_name, 
        position, 
        phone, 
        email, 
        is_active
    ) VALUES (
        1,  -- Центральный филиал
        'Павлов',
        'Артем',
        'Сергеевич',
        'lab_assistant',
        '+7 (916) 999-88-77',
        'pavlov.a@medlab.ru',
        TRUE
    )
    RETURNING employee_id INTO v_new_employee_id;
    
    RAISE NOTICE 'Новый сотрудник добавлен. ID: %, Должность: лаборант', v_new_employee_id;
END $$;

-- 4. ИЗМЕНЕНИЕ СТАТУСА СОТРУДНИКА
-- Администратор деактивирует сотрудника (увольнение/отпуск)
UPDATE Employee 
SET 
    is_active = FALSE,
    email = 'former_' || email  -- Изменяем email для архивации
WHERE employee_id = 4  -- Кузнецов Алексей
RETURNING 
    last_name || ' ' || first_name as employee_name,
    'Сотрудник деактивирован' as status;

-- 5. УПРАВЛЕНИЕ РАСПИСАНИЕМ СОТРУДНИКОВ
-- Просмотр расписания всех сотрудников филиала на неделю
SELECT 
    e.last_name || ' ' || LEFT(e.first_name, 1) || '.' as employee,
    e.position,
    TO_CHAR(s.date, 'DD.MM.YYYY') as schedule_date,
    TO_CHAR(s.date, 'Day') as day_of_week,
    s.start_time,
    s.end_time,
    s.max_patients,
    s.current_patients,
    s.slot_status,
    COUNT(a.appointment_id) as booked_appointments
FROM Schedule s
JOIN Employee e ON s.employee_id = e.employee_id
LEFT JOIN Appointment a ON s.schedule_id = a.schedule_id 
    AND a.appointment_status IN ('active', 'completed')
WHERE s.branch_id = 1
    AND s.date BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '7 days'
    AND e.is_active = TRUE
GROUP BY e.employee_id, e.last_name, e.first_name, e.position, 
         s.schedule_id, s.date, s.start_time, s.end_time, s.max_patients, 
         s.current_patients, s.slot_status
ORDER BY e.position, s.date, s.start_time;

-- 6. МАССОВОЕ СОЗДАНИЕ РАСПИСАНИЯ ПО ШАБЛОНУ
-- Администратор создает расписание на следующую неделю по шаблону
DO $$
DECLARE
    v_template RECORD;
    v_current_date DATE;
    v_day_counter INT;
BEGIN
    -- Удаляем старое расписание на следующую неделю (если есть)
    DELETE FROM Schedule 
    WHERE branch_id = 1 
    AND date BETWEEN CURRENT_DATE + INTERVAL '7 days' AND CURRENT_DATE + INTERVAL '14 days';
    
    -- Создаем расписание на каждый день следующей недели
    FOR v_day_counter IN 0..6 LOOP
        v_current_date := CURRENT_DATE + INTERVAL '7 days' + (v_day_counter || ' days')::INTERVAL;
        
        -- Получаем шаблон для этого дня недели
        FOR v_template IN (
            SELECT * FROM Schedule_Templates 
            WHERE branch_id = 1 
            AND day_of_week = EXTRACT(DOW FROM v_current_date) + 1
        ) LOOP
            -- Создаем слоты по шаблону для каждого активного сотрудника нужной должности
            INSERT INTO Schedule (branch_id, employee_id, date, start_time, end_time, max_patients)
            SELECT 
                v_template.branch_id,
                e.employee_id,
                v_current_date,
                v_template.start_time,
                v_template.end_time,
                v_template.max_patients_per_slot
            FROM Employee e
            WHERE e.branch_id = v_template.branch_id
                AND e.position = 'lab_assistant'  -- Создаем расписание для лаборантов
                AND e.is_active = TRUE
            ON CONFLICT DO NOTHING;
        END LOOP;
    END LOOP;
    
    RAISE NOTICE 'Расписание на следующую неделю создано по шаблону';
END $$;

-- 7. УПРАВЛЕНИЕ УСЛУГАМИ ФИЛИАЛА
-- Просмотр и редактирование каталога услуг филиала
SELECT 
    sv.service_id,
    sv.code,
    sv.name as service_name,
    sv.price as base_price,
    bs.local_price as branch_price,
    CASE 
        WHEN bs.local_price IS NOT NULL THEN bs.local_price
        ELSE sv.price
    END as final_price,
    bs.is_available,
    sv.duration_minutes,
    CASE 
        WHEN bs.is_available = TRUE THEN 'Доступна'
        ELSE 'Недоступна'
    END as availability,
    sv.is_active as service_active
FROM Service sv
LEFT JOIN Branch_Services bs ON sv.service_id = bs.service_id 
    AND bs.branch_id = 1  -- Центральный филиал
WHERE sv.is_active = TRUE
ORDER BY sv.code;

-- 8. ИЗМЕНЕНИЕ ЦЕНЫ УСЛУГИ В ФИЛИАЛЕ
-- Администратор устанавливает локальную цену
INSERT INTO Branch_Services (branch_id, service_id, is_available, local_price)
VALUES (1, 5, TRUE, 1900.00)  -- COVID-19 ПЦР по цене 1900 руб.
ON CONFLICT (branch_id, service_id) 
DO UPDATE SET 
    local_price = EXCLUDED.local_price,
    is_available = EXCLUDED.is_available
RETURNING 
    'Цена обновлена для услуги ' || (SELECT name FROM Service WHERE service_id = 5) as status,
    local_price || ' руб.' as new_price;

-- 9. ОТКЛЮЧЕНИЕ УСЛУГИ В ФИЛИАЛЕ
-- Временное отключение услуги (нет расходников/оборудование на ремонте)
UPDATE Branch_Services 
SET is_available = FALSE
WHERE branch_id = 1 AND service_id = 7  -- УЗИ брюшной полости
RETURNING 
    'Услуга ' || (SELECT name FROM Service WHERE service_id = 7) || ' временно недоступна' as message;

-- 10. АНАЛИЗ ЗАГРУЖЕННОСТИ ФИЛИАЛА
-- Статистика за последние 30 дней
WITH branch_stats AS (
    SELECT 
        b.name as branch_name,
        COUNT(DISTINCT a.appointment_id) as total_appointments,
        COUNT(DISTINCT CASE WHEN a.appointment_status = 'completed' THEN a.appointment_id END) as completed,
        COUNT(DISTINCT CASE WHEN a.appointment_status = 'cancelled' THEN a.appointment_id END) as cancelled,
        COUNT(DISTINCT CASE WHEN a.appointment_status = 'no_show' THEN a.appointment_id END) as no_show,
        COUNT(DISTINCT a.patient_id) as unique_patients,
        COUNT(DISTINCT e.employee_id) as active_employees,
        COALESCE(SUM(asv.price * asv.quantity), 0) as total_revenue,
        ROUND(COUNT(DISTINCT CASE WHEN a.appointment_status = 'completed' THEN a.appointment_id END)::DECIMAL / 
              NULLIF(COUNT(DISTINCT a.appointment_id), 0) * 100, 1) as completion_rate
    FROM Branch b
    LEFT JOIN Appointment a ON b.branch_id = a.branch_id
    LEFT JOIN Schedule s ON a.schedule_id = s.schedule_id
    LEFT JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
    LEFT JOIN Employee e ON b.branch_id = e.branch_id AND e.is_active = TRUE
    WHERE b.branch_id = 1
        AND s.date >= CURRENT_DATE - INTERVAL '30 days'
        AND s.date <= CURRENT_DATE
    GROUP BY b.branch_id, b.name
)
SELECT 
    branch_name,
    total_appointments,
    completed,
    cancelled,
    no_show,
    unique_patients,
    active_employees,
    total_revenue || ' руб.' as revenue,
    completion_rate || '%' as completion_rate,
    ROUND(total_revenue / NULLIF(active_employees, 0), 0) || ' руб.' as revenue_per_employee
FROM branch_stats;

-- 11. АНАЛИЗ ПОПУЛЯРНОСТИ УСЛУГ
-- Какие услуги самые востребованные в филиале
SELECT 
    sv.name as service_name,
    COUNT(asv.appointment_id) as total_orders,
    SUM(asv.quantity) as total_quantity,
    MIN(asv.price) as min_price,
    MAX(asv.price) as max_price,
    ROUND(AVG(asv.price), 2) || ' руб.' as avg_price,
    SUM(asv.price * asv.quantity) || ' руб.' as total_revenue,
    ROUND(COUNT(asv.appointment_id) * 100.0 / SUM(COUNT(asv.appointment_id)) OVER (), 1) || '%' as percentage
FROM Appointment_Services asv
JOIN Service sv ON asv.service_id = sv.service_id
JOIN Appointment a ON asv.appointment_id = a.appointment_id
WHERE a.branch_id = 1
    AND a.appointment_date >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY sv.service_id, sv.name
ORDER BY total_revenue DESC
LIMIT 10;

-- 12. УПРАВЛЕНИЕ ШАБЛОНАМИ РАСПИСАНИЯ
-- Просмотр и редактирование шаблонов
SELECT 
    template_id,
    day_of_week,
    CASE day_of_week
        WHEN 1 THEN 'Понедельник'
        WHEN 2 THEN 'Вторник'
        WHEN 3 THEN 'Среда'
        WHEN 4 THEN 'Четверг'
        WHEN 5 THEN 'Пятница'
        WHEN 6 THEN 'Суббота'
        WHEN 7 THEN 'Воскресенье'
    END as day_name,
    start_time,
    end_time,
    slot_duration || ' мин.' as slot_duration,
    max_patients_per_slot,
    ROUND(EXTRACT(EPOCH FROM (end_time - start_time)) / 60 / slot_duration) as total_slots_per_day
FROM Schedule_Templates
WHERE branch_id = 1
ORDER BY day_of_week;

-- 13. БЛОКИРОВКА СЛОТОВ НА ТЕХОБСЛУЖИВАНИЕ
-- Администратор блокирует слоты на определенное время
INSERT INTO Schedule (branch_id, employee_id, date, start_time, end_time, max_patients, current_patients, slot_status)
SELECT 
    1,  -- branch_id
    NULL,  -- нет сотрудника (техобслуживание)
    CURRENT_DATE + INTERVAL '3 days',
    '14:00',
    '16:00',
    0,  -- нельзя записаться
    0,
    'cancelled'  -- статус отменен
ON CONFLICT DO NOTHING;

SELECT 'Слоты заблокированы на техническое обслуживание' as message;

-- 14. ПРОСМОТР ФИНАНСОВОЙ СТАТИСТИКИ
-- Ежедневная, недельная и месячная статистика
WITH daily_stats AS (
    SELECT 
        DATE_TRUNC('day', s.date) as stat_date,
        COUNT(DISTINCT a.appointment_id) as appointments,
        SUM(asv.price * asv.quantity) as revenue
    FROM Appointment a
    JOIN Schedule s ON a.schedule_id = s.schedule_id
    JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
    WHERE a.branch_id = 1
        AND a.appointment_status = 'completed'
        AND s.date >= CURRENT_DATE - INTERVAL '30 days'
    GROUP BY DATE_TRUNC('day', s.date)
)
SELECT 
    TO_CHAR(stat_date, 'DD.MM.YYYY') as date,
    appointments,
    revenue || ' руб.' as daily_revenue,
    ROUND(AVG(revenue) OVER (ORDER BY stat_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 0) || ' руб.' as weekly_avg,
    ROUND(SUM(revenue) OVER (ORDER BY stat_date ROWS BETWEEN 29 PRECEDING AND CURRENT ROW), 0) || ' руб.' as monthly_total
FROM daily_stats
ORDER BY stat_date DESC;

-- 15. ЭКСПОРТ ДАННЫХ ДЛЯ БУХГАЛТЕРИИ
-- Формирование отчета по оказанным услугам за месяц
SELECT 
    a.appointment_number as "Номер записи",
    TO_CHAR(s.date, 'DD.MM.YYYY') as "Дата оказания",
    p.last_name || ' ' || p.first_name || ' ' || COALESCE(p.middle_name, '') as "Пациент",
    p.phone as "Телефон пациента",
    sv.name as "Услуга",
    asv.quantity as "Количество",
    asv.price || ' руб.' as "Цена",
    (asv.quantity * asv.price) || ' руб.' as "Сумма",
    e.last_name || ' ' || LEFT(e.first_name, 1) || '.' as "Сотрудник",
    a.appointment_status as "Статус"
FROM Appointment a
JOIN Patient p ON a.patient_id = p.patient_id
JOIN Schedule s ON a.schedule_id = s.schedule_id
JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
JOIN Service sv ON asv.service_id = sv.service_id
LEFT JOIN Employee e ON s.employee_id = e.employee_id
WHERE a.branch_id = 1
    AND a.appointment_status = 'completed'
    AND s.date >= DATE_TRUNC('month', CURRENT_DATE)
    AND s.date < DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '1 month'
ORDER BY s.date, a.appointment_number;

-- 16. УПРАВЛЕНИЕ ПРАЗДНИЧНЫМИ ДНЯМИ
-- Отметка выходных дней в расписании
DO $$
DECLARE
    v_holiday_date DATE := '2024-01-01';  -- Новый год (пример)
BEGIN
    -- Отменяем все записи на праздничный день
    UPDATE Appointment a
    SET 
        appointment_status = 'cancelled',
        patient_notes = COALESCE(a.patient_notes, '') || ' Отменено в связи с праздничным днем.'
    FROM Schedule s
    WHERE a.schedule_id = s.schedule_id
        AND s.date = v_holiday_date
        AND a.appointment_status = 'active'
        AND s.branch_id = 1;
    
    -- Блокируем все слоты на праздничный день
    UPDATE Schedule 
    SET 
        slot_status = 'cancelled',
        max_patients = 0
    WHERE date = v_holiday_date
        AND branch_id = 1;
    
    RAISE NOTICE 'Праздничный день % отмечен как выходной', v_holiday_date;
END $$;

-- 17. АНАЛИЗ ЭФФЕКТИВНОСТИ СОТРУДНИКОВ
-- Кто из сотрудников сколько пациентов принял
SELECT 
    e.last_name || ' ' || e.first_name || ' ' || COALESCE(e.middle_name, '') as employee_name,
    e.position,
    COUNT(DISTINCT a.appointment_id) as total_appointments,
    COUNT(DISTINCT a.patient_id) as unique_patients,
    COALESCE(SUM(asv.price * asv.quantity), 0) || ' руб.' as generated_revenue,
    ROUND(COUNT(DISTINCT a.appointment_id) * 100.0 / NULLIF(SUM(COUNT(DISTINCT a.appointment_id)) OVER (), 0), 1) || '%' as share_of_total,
    ROUND(AVG(EXTRACT(EPOCH FROM (a.actual_visit_time - (s.date + s.start_time::interval)))/60) FILTER (WHERE a.actual_visit_time IS NOT NULL), 1) as avg_delay_minutes
FROM Employee e
LEFT JOIN Schedule s ON e.employee_id = s.employee_id
LEFT JOIN Appointment a ON s.schedule_id = a.schedule_id 
    AND a.appointment_status = 'completed'
LEFT JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
WHERE e.branch_id = 1
    AND e.is_active = TRUE
    AND s.date >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY e.employee_id, e.last_name, e.first_name, e.middle_name, e.position
ORDER BY generated_revenue DESC NULLS LAST;

-- 18. РЕЗЕРВИРОВАНИЕ КОНТАКТОВ ПАЦИЕНТОВ ДЛЯ АКЦИЙ
-- Экспорт данных для маркетинговых рассылок
SELECT 
    p.patient_id,
    p.last_name || ' ' || p.first_name as patient_name,
    p.phone,
    p.email,
    TO_CHAR(p.birth_date, 'DD.MM.YYYY') as birth_date,
    TO_CHAR(MAX(a.appointment_date), 'DD.MM.YYYY') as last_visit,
    COUNT(a.appointment_id) as total_visits,
    COALESCE(SUM(asv.price * asv.quantity), 0) as total_spent,
    STRING_AGG(DISTINCT sv.name, ', ' ORDER BY sv.name) as services_used
FROM Patient p
LEFT JOIN Appointment a ON p.patient_id = a.patient_id
LEFT JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
LEFT JOIN Service sv ON asv.service_id = sv.service_id
WHERE a.branch_id = 1 OR a.branch_id IS NULL
GROUP BY p.patient_id, p.last_name, p.first_name, p.phone, p.email, p.birth_date
HAVING COUNT(a.appointment_id) > 0
ORDER BY total_spent DESC;

-- 19. СИСТЕМНЫЕ УВЕДОМЛЕНИЯ ДЛЯ АДМИНИСТРАТОРА
-- Какие действия требуют внимания администратора
SELECT 
    'Просроченные записи' as alert_type,
    COUNT(*) as count,
    'Записи старше 2 дней требуют обработки' as message
FROM Appointment a
JOIN Schedule s ON a.schedule_id = s.schedule_id
WHERE a.branch_id = 1
    AND a.appointment_status = 'active'
    AND s.date < CURRENT_DATE - INTERVAL '2 days'

UNION ALL

SELECT 
    'Неактивные сотрудники',
    COUNT(*),
    'Требуется активация или удаление'
FROM Employee 
WHERE branch_id = 1 
    AND is_active = FALSE

UNION ALL

SELECT 
    'Популярные услуги без локальной цены',
    COUNT(*),
    'Рекомендуется установить локальные цены'
FROM Service sv
WHERE sv.is_active = TRUE
    AND NOT EXISTS (
        SELECT 1 FROM Branch_Services 
        WHERE branch_id = 1 
        AND service_id = sv.service_id 
        AND local_price IS NOT NULL
    )

ORDER BY count DESC;