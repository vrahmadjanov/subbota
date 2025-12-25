-- Тестовый скрипт для базы данных сервиса отправки уведомлений
-- Выполняется после tables2.sql

-- ============================================
-- РАЗДЕЛ 1: ОЧИСТКА ДАННЫХ (для повторного запуска)
-- ============================================
TRUNCATE TABLE NotificationAttempt CASCADE;
TRUNCATE TABLE NotificationTask CASCADE;
TRUNCATE TABLE NotificationTemplate CASCADE;
TRUNCATE TABLE NotificationProvider CASCADE;

-- ============================================
-- РАЗДЕЛ 2: ВСТАВКА ТЕСТОВЫХ ДАННЫХ
-- ============================================

-- 2.1 Провайдеры отправки уведомлений
INSERT INTO NotificationProvider (channel, name, token, is_active) VALUES
('email', 'SendGrid', 'SG.test_token_123456789', TRUE),
('email', 'AWS SES', 'aws_ses_token_abcdef', TRUE),
('sms', 'Twilio', 'twilio_token_xyz123', TRUE),
('sms', 'SMS.ru', 'smsru_token_456789', TRUE),
('sms', 'Backup SMS Provider', 'backup_token_999', FALSE);

-- 2.2 Шаблоны уведомлений
INSERT INTO NotificationTemplate (template_code, name, channel, subject, body_template, is_active) VALUES
('appt_confirmation_sms', 'Подтверждение записи SMS', 'sms', NULL, 
 'Здравствуйте, {{patient_name}}! Вы записаны на прием {{appointment_date}} в {{branch_name}}. Номер записи: {{appointment_number}}', TRUE),

('appt_confirmation_email', 'Подтверждение записи Email', 'email', 'Подтверждение записи на прием',
 'Здравствуйте, {{patient_name}}!\n\nВы успешно записаны на прием:\nДата: {{appointment_date}}\nФилиал: {{branch_name}}\nУслуги: {{services}}\nНомер записи: {{appointment_number}}\n\nС уважением,\nМедицинский центр', TRUE),

('appt_reminder_sms', 'Напоминание о приеме SMS', 'sms', NULL,
 'Напоминаем: завтра {{appointment_date}} у вас прием в {{branch_name}}. Номер: {{appointment_number}}', TRUE),

('appt_reminder_email', 'Напоминание о приеме Email', 'email', 'Напоминание о приеме',
 'Уважаемый(ая) {{patient_name}},\n\nНапоминаем о вашей записи:\nДата: {{appointment_date}}\nФилиал: {{branch_name}}\n\nПожалуйста, будьте вовремя.\n\nС уважением,\nМедицинский центр', TRUE),

('appt_cancellation_sms', 'Отмена записи SMS', 'sms', NULL,
 'Ваша запись №{{appointment_number}} на {{appointment_date}} отменена. По вопросам: {{phone}}', TRUE),

('appt_cancellation_email', 'Отмена записи Email', 'email', 'Запись отменена',
 'Уважаемый(ая) {{patient_name}},\n\nВаша запись на {{appointment_date}} была отменена.\n\nДля новой записи свяжитесь с нами.\n\nС уважением,\nМедицинский центр', TRUE),

('test_inactive_template', 'Неактивный шаблон', 'email', 'Test', 'This template is inactive', FALSE);

-- 2.3 Задачи на отправку уведомлений
INSERT INTO NotificationTask (scheduled_at, event_type, appointment_id, channel, recipient_phone, recipient_email, template_code, template_params, idempotency_key, status) VALUES
-- SMS уведомления
(CURRENT_TIMESTAMP, 'appointment_created', 1001, 'sms', '+79001234567', NULL, 'appt_confirmation_sms', 
 '{"patient_name":"Иван Иванов","appointment_date":"2025-12-25 10:00","branch_name":"Центральный филиал","appointment_number":"A-001"}',
 'appt-1001-created-sms', 'pending'),

(CURRENT_TIMESTAMP + INTERVAL '1 hour', 'appointment_reminder', 1002, 'sms', '+79009876543', NULL, 'appt_reminder_sms',
 '{"patient_name":"Мария Петрова","appointment_date":"2025-12-26 14:00","branch_name":"Северный филиал","appointment_number":"A-002"}',
 'appt-1002-reminder-sms', 'pending'),

-- Email уведомления
(CURRENT_TIMESTAMP, 'appointment_created', 1003, 'email', NULL, 'ivanov@example.com', 'appt_confirmation_email',
 '{"patient_name":"Петр Сидоров","appointment_date":"2025-12-25 11:30","branch_name":"Центральный филиал","services":"Общий анализ крови, ЭКГ","appointment_number":"A-003"}',
 'appt-1003-created-email', 'pending'),

(CURRENT_TIMESTAMP + INTERVAL '23 hours', 'appointment_reminder', 1004, 'email', NULL, 'petrova@example.com', 'appt_reminder_email',
 '{"patient_name":"Анна Смирнова","appointment_date":"2025-12-27 09:00","branch_name":"Южный филиал","appointment_number":"A-004"}',
 'appt-1004-reminder-email', 'pending'),

-- Отменённые записи
(CURRENT_TIMESTAMP, 'appointment_cancelled', 1005, 'sms', '+79005555555', NULL, 'appt_cancellation_sms',
 '{"appointment_number":"A-005","appointment_date":"2025-12-28 15:00","phone":"+7 (800) 123-45-67"}',
 'appt-1005-cancelled-sms', 'pending'),

-- Уже обработанные
(CURRENT_TIMESTAMP - INTERVAL '1 day', 'appointment_created', 1006, 'email', NULL, 'test@example.com', 'appt_confirmation_email',
 '{"patient_name":"Тест Тестов","appointment_date":"2025-12-24 10:00","branch_name":"Тестовый филиал","services":"Консультация","appointment_number":"A-006"}',
 'appt-1006-created-email', 'sent'),

(CURRENT_TIMESTAMP - INTERVAL '2 days', 'appointment_created', 1007, 'sms', '+79007777777', NULL, 'appt_confirmation_sms',
 '{"patient_name":"Ошибка Ошибкин","appointment_date":"2025-12-23 16:00","branch_name":"Филиал","appointment_number":"A-007"}',
 'appt-1007-created-sms', 'failed');

-- 2.4 Попытки отправки уведомлений
-- Успешная отправка
INSERT INTO NotificationAttempt (notification_id, attempt_no, started_at, finished_at, result_status) VALUES
(6, 1, CURRENT_TIMESTAMP - INTERVAL '1 day', CURRENT_TIMESTAMP - INTERVAL '1 day' + INTERVAL '2 seconds', 'success');

-- Неудачные попытки с ошибками
INSERT INTO NotificationAttempt (notification_id, attempt_no, started_at, finished_at, result_status, error_code, error_message) VALUES
(7, 1, CURRENT_TIMESTAMP - INTERVAL '2 days', CURRENT_TIMESTAMP - INTERVAL '2 days' + INTERVAL '5 seconds', 'failed', 'ERR_NETWORK', 'Connection timeout'),
(7, 2, CURRENT_TIMESTAMP - INTERVAL '2 days' + INTERVAL '5 minutes', CURRENT_TIMESTAMP - INTERVAL '2 days' + INTERVAL '5 minutes' + INTERVAL '3 seconds', 'failed', 'ERR_INVALID_NUMBER', 'Invalid phone number format'),
(7, 3, CURRENT_TIMESTAMP - INTERVAL '2 days' + INTERVAL '15 minutes', CURRENT_TIMESTAMP - INTERVAL '2 days' + INTERVAL '15 minutes' + INTERVAL '4 seconds', 'rejected', 'ERR_BLOCKED', 'Recipient blocked notifications');

-- ============================================
-- РАЗДЕЛ 3: ТЕСТОВЫЕ ЗАПРОСЫ
-- ============================================

-- Тест 3.1: Получить все активные шаблоны
SELECT 
    '=== TEST 3.1: Активные шаблоны ===' AS test_name;
SELECT template_code, name, channel, is_active 
FROM NotificationTemplate 
WHERE is_active = TRUE
ORDER BY channel, template_code;

-- Тест 3.2: Получить задачи, готовые к отправке
SELECT 
    '=== TEST 3.2: Задачи готовые к отправке ===' AS test_name;
SELECT 
    notification_id,
    appointment_id,
    channel,
    COALESCE(recipient_email, recipient_phone) AS recipient,
    template_code,
    status,
    scheduled_at
FROM NotificationTask
WHERE status = 'pending'
  AND scheduled_at <= CURRENT_TIMESTAMP
ORDER BY scheduled_at;

-- Тест 3.3: Статистика по статусам задач
SELECT 
    '=== TEST 3.3: Статистика по статусам ===' AS test_name;
SELECT 
    status,
    channel,
    COUNT(*) AS task_count
FROM NotificationTask
GROUP BY status, channel
ORDER BY status, channel;

-- Тест 3.4: История попыток для конкретной задачи
SELECT 
    '=== TEST 3.4: История попыток для задачи №7 (с ошибками) ===' AS test_name;
SELECT 
    nt.notification_id,
    nt.appointment_id,
    nt.status AS task_status,
    na.attempt_no,
    na.result_status,
    na.error_code,
    na.error_message,
    na.started_at,
    na.finished_at,
    EXTRACT(EPOCH FROM (na.finished_at - na.started_at)) AS duration_seconds
FROM NotificationTask nt
LEFT JOIN NotificationAttempt na ON nt.notification_id = na.notification_id
WHERE nt.notification_id = 7
ORDER BY na.attempt_no;

-- Тест 3.5: Активные провайдеры по каналам
SELECT 
    '=== TEST 3.5: Активные провайдеры ===' AS test_name;
SELECT 
    provider_id,
    channel,
    name,
    is_active,
    created_at
FROM NotificationProvider
WHERE is_active = TRUE
ORDER BY channel, name;

-- Тест 3.6: Задачи с детализацией попыток
SELECT 
    '=== TEST 3.6: Задачи с количеством попыток ===' AS test_name;
SELECT 
    nt.notification_id,
    nt.appointment_id,
    nt.channel,
    nt.status,
    COUNT(na.attempt_id) AS attempts_count,
    MAX(na.finished_at) AS last_attempt_time
FROM NotificationTask nt
LEFT JOIN NotificationAttempt na ON nt.notification_id = na.notification_id
GROUP BY nt.notification_id, nt.appointment_id, nt.channel, nt.status
ORDER BY nt.notification_id;

-- ============================================
-- РАЗДЕЛ 4: ТЕСТИРОВАНИЕ ТРИГГЕРОВ И ФУНКЦИЙ
-- ============================================

-- Тест 4.1: Проверка автоматического обновления updated_at
SELECT 
    '=== TEST 4.1: Обновление временной метки шаблона ===' AS test_name;
SELECT template_code, name, updated_at 
FROM NotificationTemplate 
WHERE template_code = 'appt_confirmation_sms';

-- Обновляем шаблон
UPDATE NotificationTemplate 
SET body_template = 'ОБНОВЛЕНО: Здравствуйте, {{patient_name}}! Вы записаны на прием {{appointment_date}}'
WHERE template_code = 'appt_confirmation_sms';

-- Проверяем, что updated_at изменился
SELECT template_code, name, updated_at 
FROM NotificationTemplate 
WHERE template_code = 'appt_confirmation_sms';

-- Тест 4.2: Использование функции get_next_attempt_number
SELECT 
    '=== TEST 4.2: Получение номера следующей попытки ===' AS test_name;
SELECT 
    notification_id,
    get_next_attempt_number(notification_id) AS next_attempt_no,
    (SELECT COUNT(*) FROM NotificationAttempt WHERE notification_id = nt.notification_id) AS current_attempts
FROM NotificationTask nt
WHERE notification_id IN (6, 7, 1);

-- Тест 4.3: Проверка триггера обновления статуса задачи
SELECT 
    '=== TEST 4.3: Автоматическое обновление статуса задачи ===' AS test_name;

-- Создаем новую тестовую задачу
INSERT INTO NotificationTask (scheduled_at, event_type, appointment_id, channel, recipient_email, template_code, template_params, idempotency_key, status)
VALUES (CURRENT_TIMESTAMP, 'test_event', 9999, 'email', 'test@test.com', 'appt_confirmation_email', '{"test":"data"}', 'test-trigger-001', 'processing');

-- Получаем ID созданной задачи
SELECT notification_id, status FROM NotificationTask WHERE idempotency_key = 'test-trigger-001';

-- Добавляем успешную попытку - статус должен измениться на 'sent'
INSERT INTO NotificationAttempt (notification_id, attempt_no, started_at, finished_at, result_status)
SELECT notification_id, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP + INTERVAL '1 second', 'success'
FROM NotificationTask WHERE idempotency_key = 'test-trigger-001';

-- Проверяем, что статус изменился
SELECT notification_id, status FROM NotificationTask WHERE idempotency_key = 'test-trigger-001';

-- ============================================
-- РАЗДЕЛ 5: ТЕСТИРОВАНИЕ CONSTRAINTS
-- ============================================

-- Тест 5.1: Проверка constraint на получателя (должна быть ошибка)
SELECT 
    '=== TEST 5.1: Проверка constraint получателя (ожидается ошибка) ===' AS test_name;

-- Попытка создать SMS без телефона - должна упасть
DO $$
BEGIN
    INSERT INTO NotificationTask (scheduled_at, event_type, appointment_id, channel, recipient_phone, recipient_email, template_code, template_params, idempotency_key)
    VALUES (CURRENT_TIMESTAMP, 'test', 9998, 'sms', NULL, 'email@test.com', 'appt_confirmation_sms', '{}', 'test-constraint-001');
    RAISE NOTICE 'ОШИБКА: Constraint не сработал!';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'OK: Constraint сработал правильно - SMS требует телефон';
END $$;

-- Тест 5.2: Проверка уникальности idempotency_key (должна быть ошибка)
SELECT 
    '=== TEST 5.2: Проверка уникальности idempotency_key (ожидается ошибка) ===' AS test_name;

DO $$
BEGIN
    INSERT INTO NotificationTask (scheduled_at, event_type, appointment_id, channel, recipient_phone, template_code, template_params, idempotency_key)
    VALUES (CURRENT_TIMESTAMP, 'test', 1001, 'sms', '+79001111111', 'appt_confirmation_sms', '{}', 'appt-1001-created-sms');
    RAISE NOTICE 'ОШИБКА: Уникальность idempotency_key не работает!';
EXCEPTION
    WHEN unique_violation THEN
        RAISE NOTICE 'OK: Constraint уникальности сработал правильно';
END $$;

-- ============================================
-- РАЗДЕЛ 6: ПРАКТИЧЕСКИЕ ЗАПРОСЫ
-- ============================================

-- Запрос 6.1: Получить следующую партию задач для обработки
SELECT 
    '=== ЗАПРОС 6.1: Следующие 5 задач для отправки ===' AS query_name;
SELECT 
    nt.notification_id,
    nt.appointment_id,
    nt.channel,
    nt.recipient_phone,
    nt.recipient_email,
    nt.template_code,
    nt.template_params,
    nt.scheduled_at,
    ntmpl.body_template
FROM NotificationTask nt
JOIN NotificationTemplate ntmpl ON nt.template_code = ntmpl.template_code
WHERE nt.status = 'pending'
  AND nt.scheduled_at <= CURRENT_TIMESTAMP
  AND ntmpl.is_active = TRUE
ORDER BY nt.scheduled_at
LIMIT 5;

-- Запрос 6.2: Статистика неудачных отправок по кодам ошибок
SELECT 
    '=== ЗАПРОС 6.2: Статистика ошибок ===' AS query_name;
SELECT 
    error_code,
    COUNT(*) AS error_count,
    COUNT(DISTINCT notification_id) AS affected_tasks
FROM NotificationAttempt
WHERE result_status IN ('failed', 'rejected')
  AND error_code IS NOT NULL
GROUP BY error_code
ORDER BY error_count DESC;

-- Запрос 6.3: Задачи, требующие повторной отправки
SELECT 
    '=== ЗАПРОС 6.3: Задачи для retry (< 3 попыток) ===' AS query_name;
SELECT 
    nt.notification_id,
    nt.appointment_id,
    nt.channel,
    COUNT(na.attempt_id) AS attempt_count,
    MAX(na.finished_at) AS last_attempt,
    MAX(na.error_message) AS last_error
FROM NotificationTask nt
LEFT JOIN NotificationAttempt na ON nt.notification_id = na.notification_id
WHERE nt.status = 'processing'
GROUP BY nt.notification_id, nt.appointment_id, nt.channel
HAVING COUNT(na.attempt_id) < 3
ORDER BY MAX(na.finished_at);

-- Запрос 6.4: Отчет по отправкам за период
SELECT 
    '=== ЗАПРОС 6.4: Отчет по отправкам ===' AS query_name;
SELECT 
    DATE(nt.created_at) AS date,
    nt.channel,
    nt.status,
    COUNT(*) AS task_count
FROM NotificationTask nt
WHERE nt.created_at >= CURRENT_TIMESTAMP - INTERVAL '7 days'
GROUP BY DATE(nt.created_at), nt.channel, nt.status
ORDER BY date DESC, channel, status;

-- Запрос 6.5: Средняя длительность отправки по каналам
SELECT 
    '=== ЗАПРОС 6.5: Средняя длительность отправки ===' AS query_name;
SELECT 
    nt.channel,
    COUNT(na.attempt_id) AS total_attempts,
    AVG(EXTRACT(EPOCH FROM (na.finished_at - na.started_at))) AS avg_duration_seconds,
    MIN(EXTRACT(EPOCH FROM (na.finished_at - na.started_at))) AS min_duration_seconds,
    MAX(EXTRACT(EPOCH FROM (na.finished_at - na.started_at))) AS max_duration_seconds
FROM NotificationTask nt
JOIN NotificationAttempt na ON nt.notification_id = na.notification_id
WHERE na.finished_at IS NOT NULL
GROUP BY nt.channel
ORDER BY nt.channel;

-- ============================================
-- РАЗДЕЛ 7: ИТОГОВАЯ СТАТИСТИКА
-- ============================================

SELECT '=== ИТОГОВАЯ СТАТИСТИКА ===' AS summary;

SELECT 
    'Всего шаблонов' AS metric,
    COUNT(*) AS value
FROM NotificationTemplate
UNION ALL
SELECT 
    'Активных шаблонов',
    COUNT(*)
FROM NotificationTemplate WHERE is_active = TRUE
UNION ALL
SELECT 
    'Всего провайдеров',
    COUNT(*)
FROM NotificationProvider
UNION ALL
SELECT 
    'Активных провайдеров',
    COUNT(*)
FROM NotificationProvider WHERE is_active = TRUE
UNION ALL
SELECT 
    'Всего задач',
    COUNT(*)
FROM NotificationTask
UNION ALL
SELECT 
    'Задач в ожидании',
    COUNT(*)
FROM NotificationTask WHERE status = 'pending'
UNION ALL
SELECT 
    'Успешно отправлено',
    COUNT(*)
FROM NotificationTask WHERE status = 'sent'
UNION ALL
SELECT 
    'Неудачных отправок',
    COUNT(*)
FROM NotificationTask WHERE status = 'failed'
UNION ALL
SELECT 
    'Всего попыток отправки',
    COUNT(*)
FROM NotificationAttempt
UNION ALL
SELECT 
    'Успешных попыток',
    COUNT(*)
FROM NotificationAttempt WHERE result_status = 'success';

-- ============================================
-- КОНЕЦ ТЕСТОВОГО СКРИПТА
-- ============================================

SELECT '=== ВСЕ ТЕСТЫ ЗАВЕРШЕНЫ ===' AS final_message;

