#!/usr/bin/env bash

# Включаем строгий режим Bash
set -euo pipefail

# Определяем директорию скрипта
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Определяем файл конфигурации
CONFIG_FILE="${1:-$SCRIPT_DIR/deploy.env}"

# Загружаем настройки развёртывания
source "$CONFIG_FILE"

# Проверяем обязательные параметры
: "${IMAGE:?IMAGE is required}"
: "${CONTAINER_NAME:?CONTAINER_NAME is required}"
: "${HOST_PORT:?HOST_PORT is required}"
: "${CONTAINER_PORT:?CONTAINER_PORT is required}"
: "${ECHO_TEXT:?ECHO_TEXT is required}"

# Формируем имя резервного контейнера
BACKUP_NAME="${CONTAINER_NAME}-backup"

# Формируем адрес приложения
URL="http://127.0.0.1:${HOST_PORT}/"

# Устанавливаем параметры Health Check
MAX_ATTEMPTS=10
DELAY=2

# Флаг наличия предыдущей версии
HAS_BACKUP=false

# Функция проверки работоспособности приложения
healthcheck() {

    # Выполняем повторные попытки проверки
    for ((attempt=1; attempt<=MAX_ATTEMPTS; attempt++)); do

        # Выводим номер текущей попытки
        echo "[INFO] Health check $attempt/$MAX_ATTEMPTS"

        # Проверяем доступность приложения
        if curl -fsS --max-time 5 "$URL" > /dev/null; then
            return 0
        fi

        # Ожидаем перед следующей попыткой
        if (( attempt < MAX_ATTEMPTS )); then
            sleep "$DELAY"
        fi

    done

    # Возвращаем ошибку проверки
    return 1
}

# Функция автоматического отката
rollback() {

    # Сообщаем о начале восстановления
    echo "[WARN] Starting rollback"

    # Удаляем неисправный контейнер при его наличии
    if docker container inspect "$CONTAINER_NAME" > /dev/null 2>&1; then
        docker rm -f "$CONTAINER_NAME" || return 2
    fi

    # Проверяем наличие предыдущей версии
    if [[ "$HAS_BACKUP" != "true" ]]; then
        echo "[ERROR] Previous version is unavailable" >&2
        return 2
    fi

    # Возвращаем резервному контейнеру исходное имя
    docker rename "$BACKUP_NAME" "$CONTAINER_NAME" || return 2

    # Запускаем предыдущую версию
    docker start "$CONTAINER_NAME" || return 2

    # Проверяем восстановленное приложение
    if healthcheck; then
        echo "[OK] Rollback completed successfully"
        return 1
    fi

    # Сообщаем о критической ошибке восстановления
    echo "[CRITICAL] Rollback failed" >&2
    return 2
}

# Проверяем отсутствие старого резервного контейнера
if docker container inspect "$BACKUP_NAME" > /dev/null 2>&1; then
    echo "[ERROR] Backup container already exists" >&2
    exit 2
fi

# Определяем режим получения Docker-образа
PULL_IMAGE="${PULL_IMAGE:-true}"

# Выбираем способ получения образа
case "$PULL_IMAGE" in

    true)
        # Загружаем образ из Docker Registry
        echo "[INFO] Pulling image: $IMAGE"
        docker pull "$IMAGE"
        ;;

    false)
        # Используем локально собранный образ
        echo "[INFO] Using local image: $IMAGE"

        # Проверяем наличие локального образа
        if ! docker image inspect "$IMAGE" > /dev/null 2>&1; then
            echo "[ERROR] Local image not found: $IMAGE" >&2
            exit 2
        fi
        ;;

    *)
        # Обрабатываем некорректное значение параметра
        echo "[ERROR] Invalid PULL_IMAGE value" >&2
        exit 2
        ;;

esac

# Проверяем наличие предыдущего контейнера
if docker container inspect "$CONTAINER_NAME" > /dev/null 2>&1; then

    # Проверяем работоспособность предыдущей версии
    if ! healthcheck; then
        echo "[ERROR] Previous deployment is unhealthy" >&2
        exit 2
    fi

    # Сохраняем предыдущий контейнер под резервным именем
    echo "[INFO] Saving previous container"
    docker rename "$CONTAINER_NAME" "$BACKUP_NAME"

    # Останавливаем резервный контейнер
    if ! docker stop "$BACKUP_NAME"; then
        docker rename "$BACKUP_NAME" "$CONTAINER_NAME" || true
        exit 2
    fi

    # Отмечаем наличие резервной версии
    HAS_BACKUP=true

fi

# Запускаем новую версию приложения
echo "[INFO] Starting new deployment"

# Проверяем успешность запуска контейнера
if docker run -d \
    --name "$CONTAINER_NAME" \
    --restart unless-stopped \
    -p "127.0.0.1:${HOST_PORT}:${CONTAINER_PORT}" \
    -e "ECHO_TEXT=$ECHO_TEXT" \
    "$IMAGE"; then

    # Проверяем работоспособность новой версии
    if healthcheck; then

        # Удаляем резервный контейнер после успешной проверки
        if [[ "$HAS_BACKUP" == "true" ]]; then
            docker rm "$BACKUP_NAME"
        fi

        # Сообщаем об успешном развёртывании
        echo "[SUCCESS] Deployment completed"
        exit 0

    fi

fi

# Сообщаем о неудачном развёртывании
echo "[ERROR] Deployment failed" >&2

# Выполняем откат и передаём его код завершения
rollback || exit $?
