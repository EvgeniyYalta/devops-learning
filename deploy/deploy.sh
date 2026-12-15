#!/usr/bin/env bash

# Завершаем скрипт при ошибке команды, неопределённой переменной
# или ошибке внутри конвейера
set -euo pipefail

# Путь к каталогу, где расположен скрипт
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Загружаем настройки
source "$SCRIPT_DIR/deploy.env"

# Проверяем наличие обязательных параметров
: "${IMAGE:?IMAGE is required}"
: "${CONTAINER_NAME:?CONTAINER_NAME is required}"
: "${HOST_PORT:?HOST_PORT is required}"
: "${CONTAINER_PORT:?CONTAINER_PORT is required}"
# Проверяем текст ответа приложения до запуска Docker
: "${ECHO_TEXT:?ECHO_TEXT is required}"

# Загружаем новую версию Docker-образа
echo "[INFO] Pulling image: $IMAGE"
docker pull "$IMAGE"

# Удаляем предыдущий контейнер, если он существует
if docker container inspect "$CONTAINER_NAME" >/dev/null 2>&1; then
    echo "[INFO] Removing old container: $CONTAINER_NAME"
    docker rm -f "$CONTAINER_NAME"
fi

# Запускаем новый контейнер
echo "[INFO] Starting container: $CONTAINER_NAME"

docker run -d \
    --name "$CONTAINER_NAME" \
    --restart unless-stopped \
    -p "127.0.0.1:${HOST_PORT}:${CONTAINER_PORT}" \
    -e "ECHO_TEXT=${ECHO_TEXT:?ECHO_TEXT is required}" \
    "$IMAGE"

# Проверяем доступность приложения
echo "[INFO] Checking application health"

for attempt in {1..10}; do
    if curl -fsS "http://127.0.0.1:${HOST_PORT}/" >/dev/null; then
        echo "[SUCCESS] Deployment completed"
        exit 0
    fi

    echo "[INFO] Waiting for application ($attempt/10)"
    sleep 2
done

# Сообщаем об ошибке, если приложение не ответило
echo "[ERROR] Application health check failed"

# Останавливаем и удаляем неисправный контейнер
echo "[INFO] Removing failed container: $CONTAINER_NAME"
docker rm -f "$CONTAINER_NAME"

# Возвращаем код ошибки
exit 1
