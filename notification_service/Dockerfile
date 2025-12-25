# Используем официальный Python образ
FROM python:3.12-slim

# Устанавливаем curl для healthcheck
RUN apt-get update && apt-get install -y curl && rm -rf /var/lib/apt/lists/*

# Устанавливаем рабочую директорию
WORKDIR /app

# Копируем файл зависимостей
COPY requirements.txt .

# Устанавливаем зависимости
RUN pip install --no-cache-dir -r requirements.txt

# Копируем код приложения
COPY ./app ./app

# Открываем порт (по умолчанию)
EXPOSE 8889

# Команда запуска (порт из переменной окружения)
CMD uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8889}

