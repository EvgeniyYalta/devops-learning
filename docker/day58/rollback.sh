#!/bin/bash

# Определяем абсолютный путь к директории скрипта
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Указываем имя тестового контейнера
CONTAINER="day58-rollback"

# Указываем адрес приложения
URL="http://127.0.0.1:9999"

# Указываем файл с идентификатором рабочего образа
IMAGE_FILE="$SCRIPT_DIR/rollback_image.txt"

# Указываем путь к скрипту Health Check
HEALTHCHECK="$SCRIPT_DIR/healthcheck_retry.sh"

# Проверяем текущее состояние приложения
echo "[INFO] Checking current deployment"

# Если приложение работает, откат не требуется
if "$HEALTHCHECK" "$URL"; then

    # Сообщаем об успешной проверке
    echo "[OK] Rollback is not required"

    # Завершаем скрипт успешно
    exit 0

fi

# Сообщаем о необходимости отката
echo "[WARN] Deployment failed. Starting rollback"

# Проверяем наличие файла с идентификатором образа
if [[ ! -s "$IMAGE_FILE" ]]; then

    # Сообщаем об отсутствии данных для восстановления
    echo "[ERROR] Rollback image file is missing or empty" >&2

    # Завершаем скрипт с критической ошибкой
    exit 2

fi

# Загружаем идентификатор предыдущего образа
OLD_IMAGE=$(cat "$IMAGE_FILE")

# Проверяем наличие рабочего образа
if ! docker image inspect "$OLD_IMAGE" > /dev/null 2>&1; then

    # Сообщаем об отсутствии образа
    echo "[ERROR] Rollback image not found" >&2

    # Завершаем скрипт с критической ошибкой
    exit 2

fi

# Выводим идентификатор восстанавливаемого образа
echo "[INFO] Restoring image: $OLD_IMAGE"

# Проверяем наличие неисправного контейнера
if docker container inspect "$CONTAINER" > /dev/null 2>&1; then

    # Удаляем неисправный контейнер
    if ! docker rm -f "$CONTAINER"; then

        # Сообщаем об ошибке удаления
        echo "[ERROR] Failed to remove container" >&2

        # Завершаем скрипт с критической ошибкой
        exit 2

    fi

fi

# Восстанавливаем предыдущую рабочую версию
if ! docker run -d \
    --name "$CONTAINER" \
    -p 127.0.0.1:9999:5678 \
    "$OLD_IMAGE" \
    -text="Day 58 stable version v1"; then

    # Сообщаем об ошибке запуска контейнера
    echo "[ERROR] Failed to restore container" >&2

    # Завершаем скрипт с критической ошибкой
    exit 2

fi

# Проверяем приложение после восстановления
if "$HEALTHCHECK" "$URL"; then

    # Сообщаем об успешном откате
    echo "[OK] Rollback completed successfully"

    # Сигнализируем о неудачном развёртывании
    exit 1

fi

# Сообщаем о неудачном восстановлении
echo "[CRITICAL] Rollback failed" >&2

# Завершаем скрипт с критической ошибкой
exit 2
