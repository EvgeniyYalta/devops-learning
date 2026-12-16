#!/bin/bash

# Получаем адрес приложения
URL="${1:-http://127.0.0.1:8085}"

# Устанавливаем максимальное количество попыток
MAX_ATTEMPTS=5

# Устанавливаем интервал между попытками
DELAY=3

# Выводим адрес проверяемого приложения
echo "[INFO] Checking application: $URL"

# Запускаем цикл повторных попыток
for ((ATTEMPT=1; ATTEMPT<=MAX_ATTEMPTS; ATTEMPT++)); do

    # Выводим номер текущей попытки
    echo "[INFO] Attempt $ATTEMPT/$MAX_ATTEMPTS"

    # Проверяем доступность приложения
    if curl -fsS --max-time 5 "$URL" > /dev/null; then

        # Сообщаем об успешной проверке
        echo "[OK] Application is available"

        # Завершаем скрипт успешно
        exit 0

    fi

    # Проверяем, остались ли повторные попытки
    if (( ATTEMPT < MAX_ATTEMPTS )); then

        # Сообщаем о временной недоступности
        echo "[WARN] Retrying in $DELAY seconds"

        # Ожидаем перед следующей попыткой
        sleep "$DELAY"

    fi

done

# Сообщаем об исчерпании всех попыток
echo "[ERROR] Application is unavailable after $MAX_ATTEMPTS attempts" >&2

# Завершаем скрипт с ошибкой
exit 1
