#!/bin/bash

# Получаем URL из аргумента или используем адрес по умолчанию
URL="${1:-http://127.0.0.1:8085}"

# Выводим адрес проверяемого приложения
echo "[INFO] Checking application: $URL"

# Проверяем доступность приложения
if curl -fsS --max-time 5 "$URL" > /dev/null; then

    # Сообщаем об успешной проверке
    echo "[OK] Application is available"

    # Завершаем скрипт успешно
    exit 0

else

    # Сообщаем об ошибке проверки
    echo "[ERROR] Application is unavailable" >&2

    # Завершаем скрипт с ошибкой
    exit 1

fi
