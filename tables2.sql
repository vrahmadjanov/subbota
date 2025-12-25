-- Создание схемы базы данных для внешнего сервиса отправки уведомлений

-- 1. Таблица NotificationTemplate (Шаблоны уведомлений)
-- Создается первой, так как на нее ссылается NotificationTask
CREATE TABLE NotificationTemplate (
    template_code VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    channel VARCHAR(10) NOT NULL,
    subject VARCHAR(200),
    body_template TEXT NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Таблица NotificationTask (Задачи на отправку уведомлений)
-- Создаем тип для status
CREATE TYPE notification_status AS ENUM ('pending', 'processing', 'sent', 'failed', 'cancelled');

CREATE TABLE NotificationTask (
    notification_id BIGSERIAL PRIMARY KEY,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    scheduled_at TIMESTAMP NOT NULL,
    event_type VARCHAR(50) NOT NULL,
    appointment_id INT NOT NULL,
    channel VARCHAR(10) NOT NULL,
    recipient_phone VARCHAR(30),
    recipient_email VARCHAR(255),
    template_code VARCHAR(50) NOT NULL,
    template_params TEXT,
    idempotency_key VARCHAR(100) UNIQUE,
    status notification_status DEFAULT 'pending',
    
    FOREIGN KEY (template_code) REFERENCES NotificationTemplate(template_code) ON DELETE RESTRICT,
    
    CONSTRAINT check_recipient CHECK (
        (channel = 'sms' AND recipient_phone IS NOT NULL) OR
        (channel = 'email' AND recipient_email IS NOT NULL)
    )
);

-- 3. Таблица NotificationAttempt (Попытки отправки)
-- Создаем тип для result_status
CREATE TYPE attempt_result_status AS ENUM ('success', 'failed', 'timeout', 'rejected');

CREATE TABLE NotificationAttempt (
    attempt_id BIGSERIAL PRIMARY KEY,
    notification_id BIGINT NOT NULL,
    attempt_no INT NOT NULL,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    finished_at TIMESTAMP,
    result_status attempt_result_status,
    error_code VARCHAR(50),
    error_message VARCHAR(4000),
    
    FOREIGN KEY (notification_id) REFERENCES NotificationTask(notification_id) ON DELETE CASCADE,
    
    CONSTRAINT unique_notification_attempt UNIQUE (notification_id, attempt_no),
    CONSTRAINT check_finished_time CHECK (finished_at IS NULL OR finished_at >= started_at)
);

-- 4. Таблица NotificationProvider (Провайдеры отправки)
CREATE TABLE NotificationProvider (
    provider_id SERIAL PRIMARY KEY,
    channel VARCHAR(10) NOT NULL,
    name VARCHAR(100) NOT NULL,
    token VARCHAR(128) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT unique_provider_channel UNIQUE (name, channel)
);

-- Создание индексов для оптимизации запросов

-- Индексы для таблицы NotificationTemplate
CREATE INDEX idx_template_channel ON NotificationTemplate(channel);
CREATE INDEX idx_template_active ON NotificationTemplate(is_active) WHERE is_active = TRUE;

-- Индексы для таблицы NotificationTask
CREATE INDEX idx_task_status ON NotificationTask(status);
CREATE INDEX idx_task_scheduled ON NotificationTask(scheduled_at, status);
CREATE INDEX idx_task_appointment ON NotificationTask(appointment_id);
CREATE INDEX idx_task_channel ON NotificationTask(channel);
CREATE INDEX idx_task_idempotency ON NotificationTask(idempotency_key);
CREATE INDEX idx_task_template ON NotificationTask(template_code);
CREATE INDEX idx_task_created ON NotificationTask(created_at);

-- Индексы для таблицы NotificationAttempt
CREATE INDEX idx_attempt_notification ON NotificationAttempt(notification_id);
CREATE INDEX idx_attempt_status ON NotificationAttempt(result_status);
CREATE INDEX idx_attempt_started ON NotificationAttempt(started_at);

-- Индексы для таблицы NotificationProvider
CREATE INDEX idx_provider_channel ON NotificationProvider(channel);
CREATE INDEX idx_provider_active ON NotificationProvider(is_active) WHERE is_active = TRUE;

-- Комментарии к таблицам
COMMENT ON TABLE NotificationTemplate IS 'Шаблоны уведомлений для различных каналов';
COMMENT ON TABLE NotificationTask IS 'Задачи на отправку уведомлений';
COMMENT ON TABLE NotificationAttempt IS 'История попыток отправки уведомлений';
COMMENT ON TABLE NotificationProvider IS 'Провайдеры для отправки уведомлений';

-- Комментарии к полям
COMMENT ON COLUMN NotificationTask.idempotency_key IS 'Ключ идемпотентности для предотвращения дублирования';
COMMENT ON COLUMN NotificationTask.template_params IS 'JSON параметры для подстановки в шаблон';
COMMENT ON COLUMN NotificationAttempt.attempt_no IS 'Номер попытки отправки (1, 2, 3...)';

-- Триггер для автоматического обновления updated_at в NotificationTemplate
CREATE OR REPLACE FUNCTION update_notification_template_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_notification_template_updated
BEFORE UPDATE ON NotificationTemplate
FOR EACH ROW EXECUTE FUNCTION update_notification_template_timestamp();

-- Триггер для автоматического обновления updated_at в NotificationProvider
CREATE OR REPLACE FUNCTION update_notification_provider_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_notification_provider_updated
BEFORE UPDATE ON NotificationProvider
FOR EACH ROW EXECUTE FUNCTION update_notification_provider_timestamp();

-- Функция для получения следующего номера попытки
CREATE OR REPLACE FUNCTION get_next_attempt_number(p_notification_id BIGINT)
RETURNS INT AS $$
DECLARE
    v_next_attempt INT;
BEGIN
    SELECT COALESCE(MAX(attempt_no), 0) + 1
    INTO v_next_attempt
    FROM NotificationAttempt
    WHERE notification_id = p_notification_id;
    
    RETURN v_next_attempt;
END;
$$ LANGUAGE plpgsql;

-- Функция для обновления статуса задачи на основе последней попытки
CREATE OR REPLACE FUNCTION update_task_status_from_attempt()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.result_status = 'success' THEN
        UPDATE NotificationTask
        SET status = 'sent'
        WHERE notification_id = NEW.notification_id;
    ELSIF NEW.result_status IN ('failed', 'timeout', 'rejected') THEN
        -- Проверяем количество попыток, если превышен лимит - помечаем как failed
        IF NEW.attempt_no >= 3 THEN
            UPDATE NotificationTask
            SET status = 'failed'
            WHERE notification_id = NEW.notification_id;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_update_task_status
AFTER INSERT OR UPDATE OF result_status ON NotificationAttempt
FOR EACH ROW
WHEN (NEW.result_status IS NOT NULL)
EXECUTE FUNCTION update_task_status_from_attempt();

