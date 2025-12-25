-- init.sql
-- Скрипт предзаполнения базы данных медицинской лаборатории

-- 1. Очистка существующих данных (опционально, для переинициализации)
TRUNCATE TABLE Appointment_History, Appointment_Services, Appointment, 
               Schedule, Schedule_Templates, Branch_Services,
               Employee, Service, Patient, Branch 
CASCADE;

-- 2. Создание филиалов
INSERT INTO Branch (name, address, phone, working_hours, is_active) VALUES
('Центральная лаборатория "МедЛаб"', 'г. Москва, ул. Центральная, 15', '+7 (495) 123-45-67', 
 '{"понедельник": "08:00-20:00", "вторник": "08:00-20:00", "среда": "08:00-20:00", "четверг": "08:00-20:00", "пятница": "08:00-20:00", "суббота": "09:00-18:00", "воскресенье": "09:00-16:00"}', 
 TRUE),
('Северный филиал', 'г. Москва, ул. Северная, 42', '+7 (495) 234-56-78', 
 '{"понедельник": "09:00-19:00", "вторник": "09:00-19:00", "среда": "09:00-19:00", "четверг": "09:00-19:00", "пятница": "09:00-19:00", "суббота": "10:00-17:00", "воскресенье": "выходной"}', 
 TRUE),
('Южный диагностический центр', 'г. Москва, пр. Южный, 7', '+7 (495) 345-67-89', 
 '{"понедельник": "07:30-21:00", "вторник": "07:30-21:00", "среда": "07:30-21:00", "четверг": "07:30-21:00", "пятница": "07:30-21:00", "суббота": "08:00-19:00", "воскресенье": "08:00-19:00"}', 
 TRUE);

-- 3. Создание услуг
INSERT INTO Service (code, name, description, price, duration_minutes, preparation_info, is_active) VALUES
('ANALYSIS_01', 'Общий анализ крови', 'Общий клинический анализ крови с лейкоцитарной формулой', 850.00, 15, 'Сдавать натощак, утром. Не принимать пищу за 8-12 часов до анализа.', TRUE),
('ANALYSIS_02', 'Биохимический анализ крови', 'Базовый биохимический анализ: глюкоза, холестерин, АЛТ, АСТ', 1500.00, 20, 'Строго натощак (10-12 часов голода). Можно пить воду.', TRUE),
('ANALYSIS_03', 'Общий анализ мочи', 'Общеклиническое исследование мочи', 450.00, 10, 'Утренняя средняя порция мочи в стерильный контейнер.', TRUE),
('ANALYSIS_04', 'Глюкоза крови', 'Анализ крови на уровень глюкозы', 350.00, 10, 'Натощак. Избегать стрессовых ситуаций перед анализом.', TRUE),
('ANALYSIS_05', 'COVID-19 ПЦР', 'ПЦР-тест на коронавирусную инфекцию', 1800.00, 30, 'Не есть, не пить, не курить за 2 часа до взятия мазка.', TRUE),
('ANALYSIS_06', 'Гормон ТТГ', 'Тиреотропный гормон гипофиза', 650.00, 15, 'Сдавать утром натощак. Женщинам - на 5-7 день цикла.', TRUE),
('ANALYSIS_07', 'УЗИ брюшной полости', 'Ультразвуковое исследование органов брюшной полости', 2200.00, 40, 'Натощак. За 3 дня исключить газообразующие продукты.', TRUE);

-- 4. Создание сотрудников
INSERT INTO Employee (branch_id, last_name, first_name, middle_name, position, phone, email, is_active) VALUES
-- Центральная лаборатория
(1, 'Иванова', 'Анна', 'Сергеевна', 'admin', '+7 (916) 111-22-33', 'admin@medlab.ru', TRUE),
(1, 'Петров', 'Дмитрий', 'Иванович', 'operator', '+7 (916) 222-33-44', 'operator1@medlab.ru', TRUE),
(1, 'Сидорова', 'Елена', 'Викторовна', 'lab_assistant', '+7 (916) 333-44-55', 'lab1@medlab.ru', TRUE),
(1, 'Кузнецов', 'Алексей', 'Петрович', 'lab_assistant', '+7 (916) 444-55-66', 'lab2@medlab.ru', TRUE),
-- Северный филиал
(2, 'Смирнов', 'Игорь', 'Алексеевич', 'admin', '+7 (916) 555-66-77', 'admin_north@medlab.ru', TRUE),
(2, 'Волкова', 'Ольга', 'Дмитриевна', 'operator', '+7 (916) 666-77-88', 'operator_north@medlab.ru', TRUE),
-- Южный филиал
(3, 'Лебедева', 'Мария', 'Андреевна', 'admin', '+7 (916) 777-88-99', 'admin_south@medlab.ru', TRUE),
(3, 'Григорьев', 'Сергей', 'Васильевич', 'lab_assistant', '+7 (916) 888-99-00', 'lab_south@medlab.ru', TRUE);

-- 5. Создание пациентов
INSERT INTO Patient (last_name, first_name, middle_name, phone, email, birth_date) VALUES
('Козлов', 'Александр', 'Владимирович', '+7 (925) 123-45-67', 'kozlov@mail.ru', '1985-05-15'),
('Морозова', 'Ирина', 'Петровна', '+7 (925) 234-56-78', 'morozova@gmail.com', '1992-11-23'),
('Никитин', 'Михаил', NULL, '+7 (925) 345-67-89', 'nikitin@yandex.ru', '1978-03-07'),
('Орлова', 'Светлана', 'Игоревна', '+7 (925) 456-78-90', 'orlova@mail.ru', '1989-07-30'),
('Романов', 'Владимир', 'Александрович', '+7 (925) 567-89-01', 'romanov@gmail.com', '1995-12-10'),
('Федорова', 'Татьяна', 'Сергеевна', '+7 (925) 678-90-12', 'fedorova@yandex.ru', '1982-09-18');

-- 6. Настройка услуг по филиалам
INSERT INTO Branch_Services (branch_id, service_id, is_available, local_price) VALUES
-- Центральная лаборатория (все услуги доступны)
(1, 1, TRUE, 850.00),
(1, 2, TRUE, 1500.00),
(1, 3, TRUE, 450.00),
(1, 4, TRUE, 350.00),
(1, 5, TRUE, 1800.00),
(1, 6, TRUE, 650.00),
(1, 7, TRUE, 2200.00),
-- Северный филиал (ограниченный набор)
(2, 1, TRUE, 850.00),
(2, 3, TRUE, 450.00),
(2, 4, TRUE, 350.00),
(2, 5, TRUE, 1900.00), -- дороже на 100 руб
(2, 6, FALSE, NULL),  -- недоступно
(2, 7, FALSE, NULL),  -- недоступно
-- Южный филиал
(3, 1, TRUE, 800.00),  -- дешевле на 50 руб
(3, 2, TRUE, 1500.00),
(3, 5, TRUE, 1800.00),
(3, 7, TRUE, 2100.00); -- дешевле на 100 руб

-- 7. Создание шаблонов расписания
INSERT INTO Schedule_Templates (branch_id, day_of_week, start_time, end_time, slot_duration, max_patients_per_slot) VALUES
-- Центральная лаборатория (пн-пт)
(1, 1, '08:00', '20:00', 30, 2),
(1, 2, '08:00', '20:00', 30, 2),
(1, 3, '08:00', '20:00', 30, 2),
(1, 4, '08:00', '20:00', 30, 2),
(1, 5, '08:00', '20:00', 30, 2),
(1, 6, '09:00', '18:00', 30, 1), -- суббота меньше пациентов
(1, 7, '09:00', '16:00', 45, 1), -- воскресенье реже слоты
-- Северный филиал
(2, 1, '09:00', '19:00', 30, 2),
(2, 2, '09:00', '19:00', 30, 2),
(2, 3, '09:00', '19:00', 30, 2),
(2, 4, '09:00', '19:00', 30, 2),
(2, 5, '09:00', '19:00', 30, 2),
(2, 6, '10:00', '17:00', 45, 1),
-- Южный филиал (длинный день)
(3, 1, '07:30', '21:00', 30, 3), -- больше пациентов в слоте
(3, 2, '07:30', '21:00', 30, 3),
(3, 3, '07:30', '21:00', 30, 3),
(3, 4, '07:30', '21:00', 30, 3),
(3, 5, '07:30', '21:00', 30, 3),
(3, 6, '08:00', '19:00', 30, 2),
(3, 7, '08:00', '19:00', 30, 2);

-- 8. Создание расписания на ближайшие 3 дня
INSERT INTO Schedule (branch_id, employee_id, date, start_time, end_time, max_patients, current_patients, slot_status) VALUES
-- Сегодня (центральный филиал)
(1, 2, CURRENT_DATE, '09:00', '09:30', 2, 1, 'busy'),
(1, 2, CURRENT_DATE, '09:30', '10:00', 2, 0, 'free'),
(1, 2, CURRENT_DATE, '10:00', '10:30', 2, 1, 'busy'),
(1, 3, CURRENT_DATE, '11:00', '11:30', 1, 0, 'free'),
(1, 3, CURRENT_DATE, '14:00', '14:30', 1, 0, 'free'),
-- Завтра (северный филиал)
(2, 6, CURRENT_DATE + INTERVAL '1 day', '10:00', '10:30', 2, 0, 'free'),
(2, 6, CURRENT_DATE + INTERVAL '1 day', '10:30', '11:00', 2, 0, 'free'),
(2, 6, CURRENT_DATE + INTERVAL '1 day', '11:00', '11:30', 2, 0, 'free'),
-- Послезавтра (южный филиал)
(3, 8, CURRENT_DATE + INTERVAL '2 days', '08:00', '08:30', 3, 0, 'free'),
(3, 8, CURRENT_DATE + INTERVAL '2 days', '08:30', '09:00', 3, 0, 'free'),
(3, 8, CURRENT_DATE + INTERVAL '2 days', '09:00', '09:30', 3, 0, 'free'),
(3, 8, CURRENT_DATE + INTERVAL '2 days', '16:00', '16:30', 3, 0, 'free');

-- 9. Создание записей на прием
INSERT INTO Appointment (patient_id, branch_id, schedule_id, appointment_number, appointment_status, created_by, patient_notes, confirmation_sent, actual_visit_time) VALUES
-- Завершенная запись
(1, 1, 1, 'AP-' || TO_CHAR(CURRENT_DATE, 'YYYYMMDD') || '-001', 'completed', 'operator_1', 'Пациент готовился по инструкции', TRUE, CURRENT_TIMESTAMP - INTERVAL '2 hours'),
-- Активная запись на сегодня
(2, 1, 3, 'AP-' || TO_CHAR(CURRENT_DATE, 'YYYYMMDD') || '-002', 'active', 'system', 'Аллергия на латекс', TRUE, NULL),
-- Отмененная запись
(3, 2, 6, 'AP-' || TO_CHAR(CURRENT_DATE + INTERVAL '1 day', 'YYYYMMDD') || '-001', 'cancelled', 'patient_self', 'Передумал', FALSE, NULL),
-- Запись на послезавтра
(4, 3, 10, 'AP-' || TO_CHAR(CURRENT_DATE + INTERVAL '2 days', 'YYYYMMDD') || '-001', 'active', 'operator_2', 'Нужен больничный лист', TRUE, NULL),
-- Пациент не явился
(5, 1, 2, 'AP-' || TO_CHAR(CURRENT_DATE - INTERVAL '1 day', 'YYYYMMDD') || '-001', 'no_show', 'system', 'Не отвечает на звонки', TRUE, NULL);

-- 10. Добавление услуг к записям
INSERT INTO Appointment_Services (appointment_id, service_id, quantity, price) VALUES
(1, 1, 1, 850.00),   -- Козлов: общий анализ крови
(1, 4, 1, 350.00),   -- Козлов: глюкоза крови
(2, 2, 1, 1500.00),  -- Морозова: биохимия
(2, 6, 1, 650.00),   -- Морозова: гормон ТТГ
(4, 5, 1, 1800.00),  -- Орлова: COVID тест
(4, 7, 1, 2100.00);  -- Орлова: УЗИ (по цене филиала)

-- 11. Создание истории изменений статусов (автоматически делается триггером, но добавим для примера)
INSERT INTO Appointment_History (appointment_id, old_status, new_status, changed_by, notes) VALUES
(1, 'active', 'completed', 'operator_1', 'Пациент пришел вовремя'),
(3, 'active', 'cancelled', 'patient_self', 'Отмена по телефону'),
(5, 'active', 'no_show', 'system', 'Пациент не явился, 3 звонка');

-- 12. Статистические данные для проверки
SELECT 'База данных успешно заполнена тестовыми данными!' as message;

SELECT 'Количество филиалов: ' || COUNT(*) FROM Branch
UNION ALL
SELECT 'Количество услуг: ' || COUNT(*) FROM Service
UNION ALL
SELECT 'Количество сотрудников: ' || COUNT(*) FROM Employee
UNION ALL
SELECT 'Количество пациентов: ' || COUNT(*) FROM Patient
UNION ALL
SELECT 'Количество активных записей: ' || COUNT(*) FROM Appointment WHERE appointment_status = 'active'
UNION ALL
SELECT 'Общая выручка по завершенным визитам: ' || COALESCE(SUM(asv.price * asv.quantity), 0) || ' руб' 
FROM Appointment a 
JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id 
WHERE a.appointment_status = 'completed';

-- 13. Индексы для часто используемых запросов (если еще не созданы)
-- Эти индексы уже должны быть в DDL, но на всякий случай
CREATE INDEX IF NOT EXISTS idx_appointment_patient_date ON Appointment(patient_id, appointment_date);
CREATE INDEX IF NOT EXISTS idx_schedule_branch_date ON Schedule(branch_id, date);
CREATE INDEX IF NOT EXISTS idx_service_price ON Service(price) WHERE is_active = TRUE;
CREATE INDEX IF NOT EXISTS idx_patient_birth_date ON Patient(birth_date);

-- 14. Примеры полезных представлений (views) для удобства
CREATE OR REPLACE VIEW v_active_appointments AS
SELECT 
    a.appointment_id,
    a.appointment_number,
    p.last_name || ' ' || p.first_name as patient_name,
    b.name as branch_name,
    s.date as appointment_date,
    s.start_time,
    a.appointment_status,
    COUNT(asv.service_id) as services_count,
    SUM(asv.price * asv.quantity) as total_amount
FROM Appointment a
JOIN Patient p ON a.patient_id = p.patient_id
JOIN Branch b ON a.branch_id = b.branch_id
JOIN Schedule s ON a.schedule_id = s.schedule_id
LEFT JOIN Appointment_Services asv ON a.appointment_id = asv.appointment_id
WHERE a.appointment_status = 'active'
GROUP BY a.appointment_id, p.last_name, p.first_name, b.name, s.date, s.start_time, a.appointment_status;

CREATE OR REPLACE VIEW v_free_slots AS
SELECT 
    s.schedule_id,
    b.name as branch_name,
    e.last_name || ' ' || e.first_name as employee_name,
    s.date,
    s.start_time,
    s.end_time,
    s.max_patients - s.current_patients as free_slots
FROM Schedule s
JOIN Branch b ON s.branch_id = b.branch_id
JOIN Employee e ON s.employee_id = e.employee_id
WHERE s.slot_status = 'free'
    AND s.current_patients < s.max_patients
    AND s.date >= CURRENT_DATE
ORDER BY s.date, s.start_time;

-- 15. Комментарий для пользователя
COMMENT ON DATABASE medicaldb IS 'Тестовая база данных медицинской лаборатории. Заполнена демо-данными.';