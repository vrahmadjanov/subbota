-- Создание схемы базы данных для системы записи пациентов

-- 1. Таблица Patient (Пациент)
CREATE TABLE Patient (
    patient_id SERIAL PRIMARY KEY,
    last_name VARCHAR(100) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(255),
    birth_date DATE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Таблица Branch (Филиал)
CREATE TABLE Branch (
    branch_id SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    address VARCHAR(500) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    working_hours JSON NOT NULL,
    is_active BOOLEAN DEFAULT TRUE
);

-- 3. Таблица Service (Услуга/Анализ)
CREATE TABLE Service (
    service_id SERIAL PRIMARY KEY,
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(300) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL,
    duration_minutes INT NOT NULL,
    preparation_info TEXT,
    is_active BOOLEAN DEFAULT TRUE
);

-- 4. Таблица Employee (Сотрудник)
-- Сначала создаем тип для position
CREATE TYPE employee_position AS ENUM ('admin', 'operator', 'lab_assistant');

CREATE TABLE Employee (
    employee_id SERIAL PRIMARY KEY,
    branch_id INT NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    position employee_position NOT NULL,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(255),
    is_active BOOLEAN DEFAULT TRUE,
    
    FOREIGN KEY (branch_id) REFERENCES Branch(branch_id) ON DELETE RESTRICT
);

-- 5. Таблица Schedule (Расписание)
-- Создаем тип для slot_status
CREATE TYPE slot_status_type AS ENUM ('free', 'busy', 'cancelled');

CREATE TABLE Schedule (
    schedule_id SERIAL PRIMARY KEY,
    branch_id INT NOT NULL,
    employee_id INT NOT NULL,
    date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    max_patients INT DEFAULT 1,
    current_patients INT DEFAULT 0 CHECK (current_patients <= max_patients),
    slot_status slot_status_type DEFAULT 'free',
    
    FOREIGN KEY (branch_id) REFERENCES Branch(branch_id) ON DELETE CASCADE,
    FOREIGN KEY (employee_id) REFERENCES Employee(employee_id) ON DELETE CASCADE,
    
    CONSTRAINT valid_time_range CHECK (end_time > start_time)
);

-- 6. Таблица Appointment (Запись на прием)
-- Создаем тип для appointment_status
CREATE TYPE appointment_status_type AS ENUM ('active', 'completed', 'cancelled', 'no_show');

CREATE TABLE Appointment (
    appointment_id SERIAL PRIMARY KEY,
    patient_id INT NOT NULL,
    branch_id INT NOT NULL,
    schedule_id INT NOT NULL,
    appointment_number VARCHAR(50) NOT NULL UNIQUE,
    appointment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    appointment_status appointment_status_type DEFAULT 'active',
    created_by VARCHAR(50) NOT NULL,
    patient_notes TEXT,
    confirmation_sent BOOLEAN DEFAULT FALSE,
    actual_visit_time TIMESTAMP,
    
    FOREIGN KEY (patient_id) REFERENCES Patient(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (branch_id) REFERENCES Branch(branch_id) ON DELETE CASCADE,
    FOREIGN KEY (schedule_id) REFERENCES Schedule(schedule_id) ON DELETE CASCADE
);

-- 7. Таблица Appointment_Services (Состав записи)
CREATE TABLE Appointment_Services (
    appointment_id INT NOT NULL,
    service_id INT NOT NULL,
    quantity INT DEFAULT 1,
    price DECIMAL(10,2) NOT NULL,
    
    PRIMARY KEY (appointment_id, service_id),
    FOREIGN KEY (appointment_id) REFERENCES Appointment(appointment_id) ON DELETE CASCADE,
    FOREIGN KEY (service_id) REFERENCES Service(service_id) ON DELETE RESTRICT
);

-- 8. Таблица Appointment_History (История статусов записи)
CREATE TABLE Appointment_History (
    history_id SERIAL PRIMARY KEY,
    appointment_id INT NOT NULL,
    old_status VARCHAR(50) NOT NULL,
    new_status VARCHAR(50) NOT NULL,
    changed_by VARCHAR(50) NOT NULL,
    change_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    notes TEXT,
    
    FOREIGN KEY (appointment_id) REFERENCES Appointment(appointment_id) ON DELETE CASCADE
);

-- 9. Таблица Branch_Services (Каталог услуг филиала)
CREATE TABLE Branch_Services (
    branch_id INT NOT NULL,
    service_id INT NOT NULL,
    is_available BOOLEAN DEFAULT TRUE,
    local_price DECIMAL(10,2),
    
    PRIMARY KEY (branch_id, service_id),
    FOREIGN KEY (branch_id) REFERENCES Branch(branch_id) ON DELETE CASCADE,
    FOREIGN KEY (service_id) REFERENCES Service(service_id) ON DELETE CASCADE
);

-- 10. Таблица Schedule_Templates (Шаблоны расписания)
CREATE TABLE Schedule_Templates (
    template_id SERIAL PRIMARY KEY,
    branch_id INT NOT NULL,
    day_of_week INT NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    slot_duration INT NOT NULL,
    max_patients_per_slot INT DEFAULT 1,
    
    FOREIGN KEY (branch_id) REFERENCES Branch(branch_id) ON DELETE CASCADE,
    CONSTRAINT valid_template_time_range CHECK (end_time > start_time)
);

-- 11. Таблица Notification_Outbox (Исходящие нотификации)
-- Создаем тип для notification_type
CREATE TYPE notification_type AS ENUM ('email', 'sms');

CREATE TABLE Notification_Outbox (
    outbox_id SERIAL PRIMARY KEY,
    appointment_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    event_type VARCHAR(500) NOT NULL,
    notification_type notification_type NOT NULL,
    recipient_phone VARCHAR(15),
    recipient_email VARCHAR(50),
    template_code VARCHAR(50) NOT NULL,
    template_params JSON,
    scheduled_at TIMESTAMP,
    exported_at TIMESTAMP,
    export_status VARCHAR(20),
    
    FOREIGN KEY (appointment_id) REFERENCES Appointment(appointment_id) ON DELETE CASCADE
);

-- 12. Таблица Notification_Inbox (Входящие статусы нотификаций)
CREATE TABLE Notification_Inbox (
    inbox_id SERIAL PRIMARY KEY,
    appointment_id INT NOT NULL,
    received_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    notification_id BIGINT,
    channel VARCHAR(10),
    delivery_status VARCHAR(20),
    sent_at TIMESTAMP,
    error_code VARCHAR(50),
    error_message VARCHAR(4000),
    processed_at TIMESTAMP,
    
    FOREIGN KEY (appointment_id) REFERENCES Appointment(appointment_id) ON DELETE CASCADE
);

-- Создание индексов для оптимизации запросов

-- Индексы для таблицы Patient
CREATE INDEX idx_patient_phone ON Patient(phone);
CREATE INDEX idx_patient_name ON Patient(last_name, first_name);

-- Индексы для таблицы Branch
CREATE INDEX idx_branch_active ON Branch(is_active) WHERE is_active = TRUE;

-- Индексы для таблицы Service
CREATE INDEX idx_service_active ON Service(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_service_code ON Service(code);

-- Индексы для таблицы Employee
CREATE INDEX idx_employee_branch ON Employee(branch_id);
CREATE INDEX idx_employee_active ON Employee(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_employee_name ON Employee(last_name, first_name);

-- Индексы для таблицы Schedule
CREATE INDEX idx_schedule_date ON Schedule(date);
CREATE INDEX idx_schedule_branch_employee ON Schedule(branch_id, employee_id);
CREATE INDEX idx_schedule_status ON Schedule(slot_status);
CREATE INDEX idx_schedule_date_status ON Schedule(date, slot_status);

-- Индексы для таблицы Appointment
CREATE INDEX idx_appointment_patient ON Appointment(patient_id);
CREATE INDEX idx_appointment_schedule ON Appointment(schedule_id);
CREATE INDEX idx_appointment_status ON Appointment(appointment_status);
CREATE INDEX idx_appointment_date ON Appointment(appointment_date);
CREATE INDEX idx_appointment_number ON Appointment(appointment_number);

-- Индекс для таблицы Appointment_History
CREATE INDEX idx_appointment_history_appointment ON Appointment_History(appointment_id);
CREATE INDEX idx_appointment_history_date ON Appointment_History(change_date);

-- Индексы для таблицы Branch_Services
CREATE INDEX idx_branch_services_branch ON Branch_Services(branch_id);
CREATE INDEX idx_branch_services_available ON Branch_Services(is_available) WHERE is_available = TRUE;

-- Индексы для таблицы Schedule_Templates
CREATE INDEX idx_schedule_templates_branch_day ON Schedule_Templates(branch_id, day_of_week);

-- Индексы для таблицы Notification_Outbox
CREATE INDEX idx_notification_outbox_appointment ON Notification_Outbox(appointment_id);
CREATE INDEX idx_notification_outbox_scheduled ON Notification_Outbox(scheduled_at);
CREATE INDEX idx_notification_outbox_export_status ON Notification_Outbox(export_status, exported_at);

-- Индексы для таблицы Notification_Inbox
CREATE INDEX idx_notification_inbox_appointment ON Notification_Inbox(appointment_id);
CREATE INDEX idx_notification_inbox_received ON Notification_Inbox(received_at);
CREATE INDEX idx_notification_inbox_delivery_status ON Notification_Inbox(delivery_status);

-- Комментарии к таблицам
COMMENT ON TABLE Patient IS 'Пациенты клиники';
COMMENT ON TABLE Branch IS 'Филиалы клиники';
COMMENT ON TABLE Service IS 'Услуги и анализы';
COMMENT ON TABLE Employee IS 'Сотрудники клиники';
COMMENT ON TABLE Schedule IS 'Расписание приема пациентов';
COMMENT ON TABLE Appointment IS 'Записи на прием пациентов';
COMMENT ON TABLE Appointment_Services IS 'Состав услуг в записи на прием';
COMMENT ON TABLE Appointment_History IS 'История изменений статусов записей';
COMMENT ON TABLE Branch_Services IS 'Каталог доступных услуг по филиалам';
COMMENT ON TABLE Schedule_Templates IS 'Шаблоны расписания работы филиалов';
COMMENT ON TABLE Notification_Outbox IS 'Исходящие нотификации для отправки во внешний сервис';
COMMENT ON TABLE Notification_Inbox IS 'Входящие статусы доставки нотификаций из внешнего сервиса';

-- Создание триггера для автоматического обновления current_patients в Schedule
CREATE OR REPLACE FUNCTION update_schedule_patients()
RETURNS TRIGGER AS $$
BEGIN
    -- При добавлении новой записи
    IF TG_OP = 'INSERT' THEN
        UPDATE Schedule 
        SET current_patients = current_patients + 1,
            slot_status = CASE 
                WHEN current_patients + 1 >= max_patients THEN 'busy'::slot_status_type
                ELSE 'free'::slot_status_type
            END
        WHERE schedule_id = NEW.schedule_id;
        
    -- При обновлении записи (смена schedule_id)
    ELSIF TG_OP = 'UPDATE' AND OLD.schedule_id != NEW.schedule_id THEN
        -- Уменьшаем счетчик для старого слота
        UPDATE Schedule 
        SET current_patients = current_patients - 1,
            slot_status = CASE 
                WHEN current_patients - 1 <= 0 THEN 'free'::slot_status_type
                ELSE 'busy'::slot_status_type
            END
        WHERE schedule_id = OLD.schedule_id;
        
        -- Увеличиваем счетчик для нового слота
        UPDATE Schedule 
        SET current_patients = current_patients + 1,
            slot_status = CASE 
                WHEN current_patients + 1 >= max_patients THEN 'busy'::slot_status_type
                ELSE 'free'::slot_status_type
            END
        WHERE schedule_id = NEW.schedule_id;
        
    -- При удалении записи
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE Schedule 
        SET current_patients = current_patients - 1,
            slot_status = CASE 
                WHEN current_patients - 1 <= 0 THEN 'free'::slot_status_type
                ELSE 'busy'::slot_status_type
            END
        WHERE schedule_id = OLD.schedule_id;
    END IF;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_appointment_schedule_update
AFTER INSERT OR UPDATE OF schedule_id OR DELETE ON Appointment
FOR EACH ROW EXECUTE FUNCTION update_schedule_patients();

-- Создание триггера для автоматической записи в историю статусов
CREATE OR REPLACE FUNCTION log_appointment_status_change()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.appointment_status != NEW.appointment_status THEN
        INSERT INTO Appointment_History (appointment_id, old_status, new_status, changed_by)
        VALUES (NEW.appointment_id, OLD.appointment_status::VARCHAR, NEW.appointment_status::VARCHAR, NEW.created_by);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_appointment_status_history
AFTER UPDATE OF appointment_status ON Appointment
FOR EACH ROW EXECUTE FUNCTION log_appointment_status_change();