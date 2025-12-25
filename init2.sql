-- init2.sql
-- Скрипт предзаполнения базы данных внешнего сервиса отправки уведомлений

-- 1. Очистка существующих данных (опционально, для переинициализации)
TRUNCATE TABLE NotificationAttempt, NotificationTask, NotificationTemplate, NotificationProvider CASCADE;

-- ============================================
-- 2. Создание провайдеров уведомлений
-- ============================================

INSERT INTO NotificationProvider (channel, name, token, is_active) VALUES
-- Email провайдеры
('email', 'SendGrid Primary', 'SENDGRID_API_KEY_EXAMPLE_REPLACE_WITH_REAL', TRUE),
('email', 'SendGrid Backup', 'SENDGRID_BACKUP_KEY_EXAMPLE_REPLACE_WITH_REAL', TRUE),
('email', 'AWS SES', 'AWS_SES_ACCESS_KEY_EXAMPLE_REPLACE_WITH_REAL', TRUE),
('email', 'Mailgun', 'MAILGUN_API_KEY_EXAMPLE_REPLACE_WITH_REAL', FALSE), -- резервный, неактивен

-- SMS провайдеры
('sms', 'Twilio Primary', 'TWILIO_ACCOUNT_SID_EXAMPLE_TOKEN_REPLACE_WITH_REAL', TRUE),
('sms', 'SMS.ru', 'SMSRU_API_KEY_EXAMPLE_REPLACE_WITH_REAL_KEY', TRUE),
('sms', 'Infobip', 'INFOBIP_API_KEY_EXAMPLE_REPLACE_WITH_REAL_KEY', TRUE),
('sms', 'SMS Center', 'SMSC_TOKEN_EXAMPLE_REPLACE_WITH_REAL_TOKEN', FALSE); -- резервный, неактивен

-- ============================================
-- 3. Создание шаблонов уведомлений
-- ============================================

-- 3.1 Шаблоны подтверждения создания записи
INSERT INTO NotificationTemplate (template_code, name, channel, subject, body_template, is_active) VALUES
-- SMS шаблоны
('appt_created_sms', 'Подтверждение записи - SMS', 'sms', NULL,
'Здравствуйте, {{patient_name}}! Вы записаны на прием {{appointment_date}} в {{appointment_time}} в {{branch_name}}. Номер записи: {{appointment_number}}. Услуги: {{services}}. Стоимость: {{total_amount}} руб. Справки: {{branch_phone}}',
TRUE),

('appt_created_sms_short', 'Подтверждение записи - SMS короткий', 'sms', NULL,
'{{patient_name}}, запись {{appointment_number}} на {{appointment_date}} {{appointment_time}} подтверждена. {{branch_name}}. {{branch_phone}}',
TRUE),

-- Email шаблоны
('appt_created_email', 'Подтверждение записи - Email', 'email', 
'Запись №{{appointment_number}} подтверждена',
'Здравствуйте, {{patient_name}}!

Вы успешно записаны на прием в медицинскую лабораторию.

ДЕТАЛИ ЗАПИСИ:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Номер записи: {{appointment_number}}
Дата и время: {{appointment_date}} в {{appointment_time}}
Филиал: {{branch_name}}
Адрес: {{branch_address}}
Телефон: {{branch_phone}}

НАЗНАЧЕННЫЕ УСЛУГИ:
{{services_list}}

ОБЩАЯ СТОИМОСТЬ: {{total_amount}} руб.

ПОДГОТОВКА К АНАЛИЗАМ:
{{preparation_info}}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Пожалуйста, приходите за 10 минут до назначенного времени.
При себе иметь паспорт и полис ОМС.

Если вам нужно перенести или отменить запись, свяжитесь с нами по телефону {{branch_phone}} или через личный кабинет на сайте.

С уважением,
Медицинская лаборатория "МедЛаб"',
TRUE),

-- 3.2 Шаблоны напоминаний о приеме
('appt_reminder_24h_sms', 'Напоминание за 24 часа - SMS', 'sms', NULL,
'{{patient_name}}, напоминаем: завтра {{appointment_date}} в {{appointment_time}} у вас прием в {{branch_name}}. Запись №{{appointment_number}}. Адрес: {{branch_address}}',
TRUE),

('appt_reminder_2h_sms', 'Напоминание за 2 часа - SMS', 'sms', NULL,
'Через 2 часа ваш прием! {{appointment_date}} {{appointment_time}}, {{branch_name}}. Запись №{{appointment_number}}. Не опаздывайте!',
TRUE),

('appt_reminder_24h_email', 'Напоминание за 24 часа - Email', 'email',
'Напоминание о приеме завтра',
'Уважаемый(ая) {{patient_name}},

Напоминаем о вашей записи на прием:

📅 Дата: {{appointment_date}}
🕐 Время: {{appointment_time}}
🏥 Филиал: {{branch_name}}
📍 Адрес: {{branch_address}}
📞 Телефон: {{branch_phone}}

Номер записи: {{appointment_number}}

Услуги: {{services}}
Стоимость: {{total_amount}} руб.

ВАЖНО! Не забудьте о подготовке к анализам:
{{preparation_info}}

Пожалуйста, будьте вовремя. При себе иметь паспорт.

Для отмены или переноса свяжитесь с нами не позднее чем за 3 часа.

С уважением,
Медицинская лаборатория "МедЛаб"',
TRUE),

-- 3.3 Шаблоны отмены записи
('appt_cancelled_sms', 'Отмена записи - SMS', 'sms', NULL,
'{{patient_name}}, ваша запись №{{appointment_number}} на {{appointment_date}} {{appointment_time}} отменена. Причина: {{cancellation_reason}}. Для новой записи: {{branch_phone}}',
TRUE),

('appt_cancelled_email', 'Отмена записи - Email', 'email',
'Запись №{{appointment_number}} отменена',
'Уважаемый(ая) {{patient_name}},

Ваша запись на прием была отменена.

ДЕТАЛИ ЗАПИСИ:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Номер записи: {{appointment_number}}
Дата и время: {{appointment_date}} в {{appointment_time}}
Филиал: {{branch_name}}
Статус: ОТМЕНЕНА

Причина отмены: {{cancellation_reason}}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Если вы хотите записаться на прием повторно, пожалуйста:
• Позвоните нам: {{branch_phone}}
• Запишитесь онлайн: https://medlab.ru
• Посетите филиал лично

С уважением,
Медицинская лаборатория "МедЛаб"',
TRUE),

-- 3.4 Шаблоны изменения записи
('appt_rescheduled_sms', 'Перенос записи - SMS', 'sms', NULL,
'{{patient_name}}, запись №{{appointment_number}} перенесена. Новое время: {{new_appointment_date}} в {{new_appointment_time}}. {{branch_name}}. Подтвердите получение: {{branch_phone}}',
TRUE),

('appt_rescheduled_email', 'Перенос записи - Email', 'email',
'Запись №{{appointment_number}} перенесена',
'Уважаемый(ая) {{patient_name}},

Ваша запись на прием была перенесена.

БЫЛО:
Дата: {{old_appointment_date}}
Время: {{old_appointment_time}}

СТАЛО:
✅ Дата: {{new_appointment_date}}
✅ Время: {{new_appointment_time}}

Филиал: {{branch_name}}
Адрес: {{branch_address}}
Номер записи: {{appointment_number}}

Услуги и стоимость остались без изменений.

Если новое время вам не подходит, пожалуйста, свяжитесь с нами по телефону {{branch_phone}}.

С уважением,
Медицинская лаборатория "МедЛаб"',
TRUE),

-- 3.5 Шаблоны готовности результатов
('results_ready_sms', 'Результаты готовы - SMS', 'sms', NULL,
'{{patient_name}}, результаты анализов по записи №{{appointment_number}} готовы! Получите в личном кабинете или в филиале: {{branch_name}}, {{branch_phone}}',
TRUE),

('results_ready_email', 'Результаты готовы - Email', 'email',
'Результаты анализов готовы - запись №{{appointment_number}}',
'Уважаемый(ая) {{patient_name}},

Результаты ваших анализов готовы!

Запись: {{appointment_number}}
Дата сдачи: {{appointment_date}}
Услуги: {{services}}

Вы можете получить результаты:

🔐 В личном кабинете на сайте medlab.ru
   Логин: ваш номер телефона
   
📄 Распечатанные в филиале {{branch_name}}
   Адрес: {{branch_address}}
   Время работы: {{working_hours}}
   При себе иметь паспорт
   
📧 По электронной почте (по запросу)
   Позвоните: {{branch_phone}}

ВАЖНО: Результаты анализов должны интерпретироваться врачом!

С уважением,
Медицинская лаборатория "МедЛаб"',
TRUE),

-- 3.6 Служебные шаблоны
('patient_no_show_sms', 'Пациент не явился - SMS', 'sms', NULL,
'{{patient_name}}, вы пропустили прием {{appointment_date}} в {{appointment_time}}. Запись №{{appointment_number}} аннулирована. Для новой записи: {{branch_phone}}',
TRUE),

('appt_confirmed_by_patient_sms', 'Подтверждение пациентом - SMS', 'sms', NULL,
'Спасибо за подтверждение! Ждем вас {{appointment_date}} в {{appointment_time}}. {{branch_name}}, запись №{{appointment_number}}',
TRUE),

('payment_reminder_sms', 'Напоминание об оплате - SMS', 'sms', NULL,
'{{patient_name}}, для завершения записи №{{appointment_number}} необходима оплата {{total_amount}} руб. Оплатите онлайн: {{payment_link}}',
FALSE), -- неактивен, функционал оплаты пока не реализован

-- 3.7 Маркетинговые шаблоны
('promo_discount_sms', 'Акция - скидка - SMS', 'sms', NULL,
'{{patient_name}}, специально для вас скидка {{discount_percent}}% на {{promo_services}}! Действует до {{promo_end_date}}. Запись: {{branch_phone}}',
FALSE), -- неактивен, используется только при запуске акций

('birthday_greeting_email', 'Поздравление с днем рождения - Email', 'email',
'С Днем Рождения от МедЛаб!',
'Дорогой(ая) {{patient_name}}!

Поздравляем вас с Днем Рождения! 🎉

В честь вашего праздника мы дарим вам персональную скидку 15% на любые анализы в течение месяца.

Промокод: BIRTHDAY{{patient_id}}

Желаем вам крепкого здоровья и благополучия!

С наилучшими пожеланиями,
Команда "МедЛаб"',
FALSE); -- неактивен, отправляется автоматически в день рождения

-- ============================================
-- 4. Дополнительные индексы для производительности
-- ============================================

-- Индексы уже созданы в tables2.sql, но можем добавить специфичные для данных
CREATE INDEX IF NOT EXISTS idx_template_code_active ON NotificationTemplate(template_code) WHERE is_active = TRUE;
CREATE INDEX IF NOT EXISTS idx_provider_channel_active ON NotificationProvider(channel, is_active) WHERE is_active = TRUE;

-- ============================================
-- 5. Создание полезных представлений (views)
-- ============================================

-- 5.1 Активные шаблоны по каналам
CREATE OR REPLACE VIEW v_active_templates AS
SELECT 
    template_code,
    name,
    channel,
    subject,
    LEFT(body_template, 100) || '...' as body_preview,
    updated_at
FROM NotificationTemplate
WHERE is_active = TRUE
ORDER BY channel, template_code;

-- 5.2 Активные провайдеры с информацией
CREATE OR REPLACE VIEW v_active_providers AS
SELECT 
    provider_id,
    channel,
    name,
    LEFT(token, 20) || '***' as token_masked,
    created_at,
    updated_at
FROM NotificationProvider
WHERE is_active = TRUE
ORDER BY channel, name;

-- 5.3 Статистика по задачам (будет полезна после начала использования)
CREATE OR REPLACE VIEW v_notification_stats AS
SELECT 
    channel,
    status,
    COUNT(*) as task_count,
    MIN(created_at) as first_task,
    MAX(created_at) as last_task
FROM NotificationTask
GROUP BY channel, status
ORDER BY channel, status;

-- 5.4 Шаблоны с количеством использований (будет полезна)
CREATE OR REPLACE VIEW v_template_usage AS
SELECT 
    nt.template_code,
    ntmpl.name as template_name,
    ntmpl.channel,
    COUNT(nt.notification_id) as usage_count,
    COUNT(CASE WHEN nt.status = 'sent' THEN 1 END) as sent_count,
    COUNT(CASE WHEN nt.status = 'failed' THEN 1 END) as failed_count
FROM NotificationTemplate ntmpl
LEFT JOIN NotificationTask nt ON ntmpl.template_code = nt.template_code
GROUP BY nt.template_code, ntmpl.name, ntmpl.channel
ORDER BY usage_count DESC;

-- 5.5 Провайдеры для быстрого выбора
CREATE OR REPLACE VIEW v_providers_for_channel AS
SELECT 
    channel,
    JSON_AGG(
        JSON_BUILD_OBJECT(
            'provider_id', provider_id,
            'name', name,
            'is_active', is_active
        ) ORDER BY is_active DESC, name
    ) as providers
FROM NotificationProvider
GROUP BY channel;

-- ============================================
-- 6. Функции для работы с шаблонами
-- ============================================

-- 6.1 Функция для получения активного провайдера по каналу
CREATE OR REPLACE FUNCTION get_active_provider_for_channel(p_channel VARCHAR)
RETURNS TABLE(provider_id INT, name VARCHAR, token VARCHAR) AS $$
BEGIN
    RETURN QUERY
    SELECT np.provider_id, np.name, np.token
    FROM NotificationProvider np
    WHERE np.channel = p_channel
      AND np.is_active = TRUE
    ORDER BY np.provider_id
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- 6.2 Функция для получения шаблона по коду
CREATE OR REPLACE FUNCTION get_template_body(p_template_code VARCHAR)
RETURNS TEXT AS $$
DECLARE
    v_body TEXT;
BEGIN
    SELECT body_template
    INTO v_body
    FROM NotificationTemplate
    WHERE template_code = p_template_code
      AND is_active = TRUE;
    
    RETURN v_body;
END;
$$ LANGUAGE plpgsql;

-- 6.3 Функция для замены плейсхолдеров в шаблоне
CREATE OR REPLACE FUNCTION render_template(
    p_template_code VARCHAR,
    p_params JSON
)
RETURNS TEXT AS $$
DECLARE
    v_body TEXT;
    v_key TEXT;
    v_value TEXT;
BEGIN
    -- Получаем тело шаблона
    SELECT body_template INTO v_body
    FROM NotificationTemplate
    WHERE template_code = p_template_code
      AND is_active = TRUE;
    
    IF v_body IS NULL THEN
        RAISE EXCEPTION 'Template % not found or inactive', p_template_code;
    END IF;
    
    -- Заменяем плейсхолдеры
    FOR v_key, v_value IN SELECT * FROM JSON_EACH_TEXT(p_params)
    LOOP
        v_body := REPLACE(v_body, '{{' || v_key || '}}', v_value);
    END LOOP;
    
    RETURN v_body;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- 7. Примеры использования функций
-- ============================================

-- Пример 7.1: Получить активного провайдера для SMS
SELECT 'Пример 7.1: Активный SMS провайдер' as example;
SELECT * FROM get_active_provider_for_channel('sms');

-- Пример 7.2: Рендеринг шаблона с параметрами
SELECT 'Пример 7.2: Рендеринг SMS шаблона' as example;
SELECT render_template(
    'appt_created_sms_short',
    '{"patient_name": "Иван Иванов", 
      "appointment_number": "AP-20251225-001", 
      "appointment_date": "25.12.2025", 
      "appointment_time": "10:00",
      "branch_name": "Центральная лаборатория",
      "branch_phone": "+7 (495) 123-45-67"}'::JSON
) as rendered_message;

-- ============================================
-- 8. Статистика по инициализации
-- ============================================

SELECT 'База данных сервиса уведомлений успешно инициализирована!' as message;

SELECT '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━' as separator;
SELECT 'СТАТИСТИКА ИНИЦИАЛИЗАЦИИ' as header;
SELECT '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━' as separator;

SELECT 
    'Провайдеров' as entity,
    COUNT(*) as total,
    COUNT(*) FILTER (WHERE is_active = TRUE) as active,
    COUNT(*) FILTER (WHERE channel = 'email') as email_count,
    COUNT(*) FILTER (WHERE channel = 'sms') as sms_count
FROM NotificationProvider
UNION ALL
SELECT 
    'Шаблонов',
    COUNT(*),
    COUNT(*) FILTER (WHERE is_active = TRUE),
    COUNT(*) FILTER (WHERE channel = 'email'),
    COUNT(*) FILTER (WHERE channel = 'sms')
FROM NotificationTemplate;

SELECT '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━' as separator;
SELECT 'АКТИВНЫЕ ШАБЛОНЫ ПО КАТЕГОРИЯМ' as header;
SELECT '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━' as separator;

SELECT 
    CASE 
        WHEN template_code LIKE 'appt_created%' THEN 'Создание записи'
        WHEN template_code LIKE 'appt_reminder%' THEN 'Напоминания'
        WHEN template_code LIKE 'appt_cancelled%' THEN 'Отмены'
        WHEN template_code LIKE 'appt_rescheduled%' THEN 'Переносы'
        WHEN template_code LIKE 'results_ready%' THEN 'Результаты'
        WHEN template_code LIKE 'patient_no_show%' THEN 'Неявки'
        WHEN template_code LIKE 'promo%' OR template_code LIKE 'birthday%' THEN 'Маркетинг'
        ELSE 'Прочее'
    END as category,
    channel,
    COUNT(*) as count
FROM NotificationTemplate
WHERE is_active = TRUE
GROUP BY 
    CASE 
        WHEN template_code LIKE 'appt_created%' THEN 'Создание записи'
        WHEN template_code LIKE 'appt_reminder%' THEN 'Напоминания'
        WHEN template_code LIKE 'appt_cancelled%' THEN 'Отмены'
        WHEN template_code LIKE 'appt_rescheduled%' THEN 'Переносы'
        WHEN template_code LIKE 'results_ready%' THEN 'Результаты'
        WHEN template_code LIKE 'patient_no_show%' THEN 'Неявки'
        WHEN template_code LIKE 'promo%' OR template_code LIKE 'birthday%' THEN 'Маркетинг'
        ELSE 'Прочее'
    END,
    channel
ORDER BY category, channel;

SELECT '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━' as separator;
SELECT 'Система готова к отправке уведомлений!' as status;
SELECT '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━' as separator;

-- ============================================
-- 9. Комментарии к базе данных
-- ============================================

COMMENT ON DATABASE notification_service IS 'База данных внешнего сервиса отправки уведомлений. Интегрирована с системой записи пациентов.';

-- Комментарии к view
COMMENT ON VIEW v_active_templates IS 'Список активных шаблонов уведомлений';
COMMENT ON VIEW v_active_providers IS 'Список активных провайдеров с замаскированными токенами';
COMMENT ON VIEW v_template_usage IS 'Статистика использования шаблонов';
COMMENT ON VIEW v_providers_for_channel IS 'Провайдеры, сгруппированные по каналам в JSON';

-- Комментарии к функциям
COMMENT ON FUNCTION get_active_provider_for_channel(VARCHAR) IS 'Возвращает первого активного провайдера для указанного канала';
COMMENT ON FUNCTION get_template_body(VARCHAR) IS 'Возвращает тело активного шаблона по его коду';
COMMENT ON FUNCTION render_template(VARCHAR, JSON) IS 'Рендерит шаблон, заменяя плейсхолдеры на значения из JSON параметров';

