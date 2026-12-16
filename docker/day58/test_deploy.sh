#!/usr/bin/env bash

# Включаем строгий режим Bash
set -euo pipefail

# Определяем корневую директорию репозитория
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Переходим в корневую директорию проекта
cd "$ROOT_DIR"

# Определяем путь к скрипту развёртывания
DEPLOY_SCRIPT="$ROOT_DIR/deploy/deploy.sh"

# Задаём уникальное имя тестового контейнера
CONTAINER_NAME="day58-integration-$$"

# Определяем имя резервного контейнера
BACKUP_NAME="${CONTAINER_NAME}-backup"

# Определяем тестовые Docker-образы
GOOD_IMAGE="devops-backend:day58-ci"
BAD_IMAGE="nginx:alpine"

# Определяем тестовый порт
HOST_PORT=9996

# Формируем адрес тестового приложения
URL="http://127.0.0.1:${HOST_PORT}"

# Создаём временную директорию для конфигураций
TEMP_DIR="$(mktemp -d)"

# Определяем функцию очистки тестового окружения
cleanup() {

    # Сообщаем о начале очистки
    echo "[INFO] Cleaning test environment"

    # Удаляем тестовые контейнеры при их наличии
    docker rm -f "$CONTAINER_NAME" "$BACKUP_NAME" \
        > /dev/null 2>&1 || true

    # Удаляем временные конфигурационные файлы
    rm -rf "$TEMP_DIR"
}

# Выполняем очистку при завершении скрипта
trap cleanup EXIT

# Проверяем доступность тестового порта
if [[ -n "$(ss -H -ltn "sport = :$HOST_PORT")" ]]; then
    echo "[ERROR] Test port is already in use"
    exit 1
fi

# Функция создания конфигурации развёртывания
create_config() {

    # Получаем параметры функции
    local config_file="$1"
    local image="$2"
    local response="$3"

    # Записываем параметры во временный файл
    cat > "$config_file" <<EOF
IMAGE="$image"
CONTAINER_NAME="$CONTAINER_NAME"
HOST_PORT="$HOST_PORT"
CONTAINER_PORT="5678"
ECHO_TEXT="$response"
PULL_IMAGE="false"
EOF
}

# Функция проверки ответа приложения
check_response() {

    # Получаем ожидаемый ответ
    local expected="$1"

    # Получаем фактический HTTP-ответ
    local actual
    actual="$(curl -fsS --max-time 5 "$URL")"

    # Сравниваем ожидаемый и фактический ответы
    if [[ "$actual" != "$expected" ]]; then
        echo "[ERROR] Unexpected application response"
        echo "[ERROR] Expected: $expected"
        echo "[ERROR] Actual: $actual"
        return 1
    fi

    # Подтверждаем успешную проверку
    echo "[OK] Application response: $actual"
}

# Функция проверки отсутствия резервного контейнера
check_backup_removed() {

    # Проверяем наличие резервного контейнера
    if docker container inspect "$BACKUP_NAME" \
        > /dev/null 2>&1; then
        echo "[ERROR] Backup container still exists"
        return 1
    fi

    # Подтверждаем отсутствие резервного контейнера
    echo "[OK] Backup container is absent"
}

# Проверяем синтаксис Bash-скрипта развёртывания
bash -n "$DEPLOY_SCRIPT"

# Собираем рабочий Docker-образ
docker build -t "$GOOD_IMAGE" docker/day54-docker-build

# Загружаем несовместимый образ для проверки Rollback
docker pull "$BAD_IMAGE"

# Создаём конфигурацию первой версии
create_config "$TEMP_DIR/v1.env" "$GOOD_IMAGE" "Integration v1"

# Создаём конфигурацию второй версии
create_config "$TEMP_DIR/v2.env" "$GOOD_IMAGE" "Integration v2"

# Создаём конфигурацию неисправной версии
create_config "$TEMP_DIR/broken.env" "$BAD_IMAGE" "Broken v3"

# ==========================================
# TEST 1 — Первоначальное развёртывание
# ==========================================

echo "[TEST 1] Initial deployment"

# Развёртываем первую версию приложения
bash "$DEPLOY_SCRIPT" "$TEMP_DIR/v1.env"

# Проверяем ответ первой версии
check_response "Integration v1"

# Сохраняем идентификатор первого контейнера
FIRST_ID="$(docker inspect --format='{{.Id}}' "$CONTAINER_NAME")"

# Проверяем отсутствие резервного контейнера
check_backup_removed

echo "[PASS] Initial deployment"

# ==========================================
# TEST 2 — Успешное обновление
# ==========================================

echo "[TEST 2] Successful update"

# Развёртываем вторую версию приложения
bash "$DEPLOY_SCRIPT" "$TEMP_DIR/v2.env"

# Проверяем ответ второй версии
check_response "Integration v2"

# Сохраняем идентификатор рабочего контейнера
STABLE_ID="$(docker inspect --format='{{.Id}}' "$CONTAINER_NAME")"

# Проверяем, что контейнер был заменён
if [[ "$FIRST_ID" == "$STABLE_ID" ]]; then
    echo "[ERROR] Container was not replaced"
    exit 1
fi

# Проверяем удаление резервного контейнера
check_backup_removed

echo "[PASS] Successful update"

# ==========================================
# TEST 3 — Автоматический Rollback
# ==========================================

echo "[TEST 3] Failed deployment and rollback"

# Инициализируем переменную кода завершения
RESULT=0

# Запускаем неисправное развёртывание
bash "$DEPLOY_SCRIPT" "$TEMP_DIR/broken.env" || RESULT=$?

# Проверяем ожидаемый код завершения
if [[ "$RESULT" -ne 1 ]]; then
    echo "[ERROR] Unexpected exit code: $RESULT"
    exit 1
fi

# Проверяем ответ восстановленной версии
check_response "Integration v2"

# Получаем идентификатор восстановленного контейнера
RESTORED_ID="$(docker inspect --format='{{.Id}}' "$CONTAINER_NAME")"

# Сравниваем идентификаторы до и после отката
if [[ "$STABLE_ID" != "$RESTORED_ID" ]]; then
    echo "[ERROR] Original container was not restored"
    exit 1
fi

# Проверяем отсутствие резервного контейнера
check_backup_removed

echo "[PASS] Automatic rollback"

# Выводим итоговый результат всех тестов
echo "[SUCCESS] All deployment integration tests passed"

# Завершаем тестирование успешно
exit 0
