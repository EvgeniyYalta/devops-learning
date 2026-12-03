
# День 54 — GitHub Actions: Docker Build и Smoke Test

## Цель дня

Интегрировать сборку Docker-образа и автоматическую проверку
работоспособности контейнера в существующий CI pipeline.

## Практика 1. Проверка существующей конфигурации

Проверено состояние локального репозитория:

```bash
git status
git log -1 --oneline
find . -type f -iname '*dockerfile*'
ls -la .github/workflows/
grep -RnE 'docker build|build-push-action|setup-buildx-action' .github/workflows/
```

Установлено:

- Ветка main синхронизирована с origin/main.
- Рабочая директория чистая.
- Dockerfile в репозитории отсутствует.
- Автоматическая сборка Docker-образов в CI отсутствует.
- Существующие workflow работают корректно.

Проверены Dockerfile из предыдущих практик:

```bash
find ~/docker-lab -type f -iname '*dockerfile*'
ls -la ~/docker-lab/day19-compose/backend/
cat ~/docker-lab/day19-compose/backend/Dockerfile
```

Для интеграции в CI выбран существующий Dockerfile
из практики Day 19.

### Подготовка рабочей ветки

```bash
git switch -c day54-docker-build
mkdir -p docker/day54-docker-build
cp -n ~/docker-lab/day19-compose/backend/Dockerfile docker/day54-docker-build/
```

Проверено содержимое Dockerfile:

```dockerfile
# Минимальный образ с curl для HTTP-проверок
FROM alpine:3.20

# Устанавливаем curl
RUN apk add --no-cache curl

# Копируем исполняемый файл приложения из исходного образа
COPY --from=hashicorp/http-echo:1.0.0 /http-echo /http-echo

# Запускаем приложение
ENTRYPOINT ["/http-echo"]
```

Назначение инструкций:

- FROM — определяет базовый образ Alpine Linux.
- RUN — устанавливает curl без сохранения кеша пакетов.
- COPY --from — копирует исполняемый файл из другого образа.
- ENTRYPOINT — определяет основной процесс контейнера.

Результат: Dockerfile подготовлен для автоматической сборки в CI.

## Практика 2. Автоматическая сборка Docker-образа

В существующий workflow добавлен новый job docker-build.

Файл:

.github/workflows/first-ci.yml

Конфигурация:

```yaml
  docker-build:
    runs-on: ubuntu-latest
    timeout-minutes: 10

    permissions:
      contents: read

    steps:
      - name: Checkout repository
        uses: actions/checkout@fbc6f3992d24b796d5a048ff273f7fcc4a7b6c09 # v5

      - name: Build Docker image
        run: |
          docker build \
            -t devops-backend:ci \
            docker/day54-docker-build

      - name: Inspect Docker image
        run: docker image inspect devops-backend:ci
```

### Назначение параметров

- runs-on — определяет окружение GitHub Actions runner.
- timeout-minutes — ограничивает время выполнения job.
- permissions — предоставляет минимальные права чтения.
- actions/checkout — получает содержимое репозитория.
- Commit SHA — фиксирует конкретную версию action.
- docker build — собирает Docker-образ.
- -t — задаёт имя и тег образа.
- docker image inspect — выводит метаданные образа.

### Проверка изменений

```bash
git diff --check
git diff -- .github/workflows/first-ci.yml
grep -n 'uses: actions/checkout' .github/workflows/first-ci.yml
git status --short
```

Версия checkout приведена к уже используемому
в основном workflow commit SHA.

### Commit и Push

```bash
git add .github/workflows/first-ci.yml docker/day54-docker-build/Dockerfile
git diff --cached --check
git diff --cached --stat
git commit -m "Day 54: Add Docker image build to CI"
git push -u origin day54-docker-build
```

Commit: 1cb39d0

Создан Pull Request #14.

### Проверка GitHub Actions

Все необходимые проверки успешно пройдены.

Результаты:

- Docker job: Success.
- Время выполнения job: 13 секунд.
- Время сборки образа: 8 секунд.
- Успешных проверок: 8.
- Пропущенных проверок: 1.

В логах сборки подтверждено:

- Получение базового образа alpine:3.20.
- Получение образа hashicorp/http-echo:1.0.0.
- Установка curl.
- Копирование исполняемого файла http-echo.
- Экспорт слоёв образа.
- Создание образа devops-backend:ci.

Результаты docker image inspect:

- Image: devops-backend:ci.
- OS: linux.
- Architecture: amd64.
- Entrypoint: /http-echo.
- Size: 10124870 bytes.
- Количество файловых слоёв: 3.

### Merge и синхронизация

Pull Request #14 успешно объединён с main.

Merge commit: 57231eb

CI после Merge:

- Workflow run: #116.
- Status: Success.
- Duration: 23 seconds.

```bash
git switch main
git pull --ff-only
git branch -d day54-docker-build
git fetch --prune
git status
git log -4 --oneline
```

Рабочая директория чистая.

Результат: автоматическая сборка Docker-образа
интегрирована в основной CI pipeline.

## Практика 3. Docker Container Smoke Test

Цель: проверить не только успешную сборку образа,
но и фактическую работоспособность приложения.

### Подготовка

```bash
git switch -c day54-docker-smoke-test
tail -n 25 .github/workflows/first-ci.yml
cat docker/day54-docker-build/Dockerfile
git status
```

В существующий job docker-build добавлены три новых шага.

### Запуск контейнера

```yaml
      - name: Run Docker container
        run: |
          docker run -d \
            --name backend-ci \
            -p 127.0.0.1:8080:5678 \
            devops-backend:ci \
            -text="CI smoke test OK"
```

Назначение параметров:

- -d — запуск контейнера в фоновом режиме.
- --name — задаёт имя контейнера.
- -p — публикует порт приложения.
- 127.0.0.1 — ограничивает доступ интерфейсом loopback.
- 8080 — порт GitHub Actions runner.
- 5678 — порт приложения внутри контейнера.
- -text — задаёт ожидаемый текст HTTP-ответа.

### HTTP Smoke Test

```yaml
      - name: HTTP smoke test
        run: |
          response=$(curl --fail --silent --show-error \
            --retry 10 \
            --retry-connrefused \
            --retry-delay 1 \
            --max-time 5 \
            http://127.0.0.1:8080)

          echo "Response: $response"
          test "$response" = "CI smoke test OK"
```

Назначение параметров curl:

- --fail — возвращает ошибку при HTTP-кодах 400 и выше.
- --silent — отключает индикатор прогресса.
- --show-error — сохраняет вывод сообщений об ошибках.
- --retry 10 — разрешает до 10 повторных попыток.
- --retry-connrefused — повторяет запрос при отказе соединения.
- --retry-delay 1 — устанавливает интервал между попытками.
- --max-time 5 — ограничивает время отдельной попытки.

Команда test сравнивает фактический ответ приложения
с ожидаемым значением.

При несовпадении возвращается ненулевой exit code,
что приводит к ошибке шага CI.

### Очистка ресурсов

```yaml
      - name: Cleanup Docker container
        if: always()
        run: |
          docker logs backend-ci || true
          docker rm -f backend-ci || true
```

Назначение:

- always() — позволяет выполнить очистку даже после ошибки.
- docker logs — выводит журналы контейнера.
- docker rm -f — принудительно удаляет контейнер.
- || true — предотвращает ошибку шага очистки
  при ненулевом коде завершения команды.

### Проверка изменений

```bash
git diff --check
git diff -- .github/workflows/first-ci.yml
git status --short
git add .github/workflows/first-ci.yml
git diff --cached --check
git diff --cached --stat
```

### Commit и Push

```bash
git commit -m "Day 54: Add Docker container smoke test to CI"
git push -u origin day54-docker-smoke-test
```

Commit: c2426c5

Создан Pull Request #15.

### Проверка GitHub Actions

Workflow run: #120.

Все необходимые проверки успешно пройдены.

- Успешных проверок: 8.
- Пропущенных проверок: 1.
- Docker job: Success.
- Время выполнения Docker job: 7 секунд.

Результат HTTP Smoke Test:

```text
Response: CI smoke test OK
```

В логах контейнера подтверждено:

- Приложение прослушивает порт 5678.
- HTTP GET запрос успешно обработан.
- HTTP status code: 200.
- Контейнер backend-ci удалён.

### Merge и синхронизация

Pull Request #15 успешно объединён с main.

Merge commit: d7d7819

CI после Merge:

- Workflow run: #121.
- Status: Success.
- Duration: 18 seconds.
- Docker job duration: 14 seconds.

```bash
git switch main
git pull --ff-only
git branch -d day54-docker-smoke-test
git fetch --prune
git status
git log -5 --oneline
tail -n 55 .github/workflows/first-ci.yml
```

Локальная ветка main синхронизирована с origin/main.

Рабочая директория чистая.

## Итоговая архитектура Docker job

```text
Checkout repository
        |
        v
Build Docker image
        |
        v
Inspect Docker image
        |
        v
Run Docker container
        |
        v
HTTP smoke test
        |
        v
Cleanup Docker container
```

## Созданные и изменённые файлы

- docker/day54-docker-build/Dockerfile
- .github/workflows/first-ci.yml

## Изученные технологии и инструменты

- Docker Build в GitHub Actions.
- Docker image inspection.
- Автоматизированное тестирование контейнеров.
- HTTP Smoke Test.
- Curl retry logic.
- Проверка содержимого HTTP-ответа.
- Exit codes в CI.
- Cleanup с условием always().
- Ограничение сетевого доступа через loopback.
- Минимальные permissions.
- Фиксация GitHub Actions по commit SHA.
- Feature Branch Workflow.
- Pull Request и Merge.

## Итог дня

В существующий CI pipeline интегрирован полноценный
процесс сборки и базового функционального тестирования
Docker-контейнера.

CI автоматически:

1. Получает исходный код.
2. Собирает Docker-образ.
3. Проверяет метаданные образа.
4. Запускает контейнер.
5. Выполняет HTTP-запрос.
6. Проверяет ожидаемый ответ приложения.
7. Выводит логи контейнера.
8. Удаляет тестовый контейнер.

Все существующие CI-проверки сохранены.

Оба Pull Request успешно объединены с main.
CI после каждого Merge завершился успешно.

Docker Build и HTTP Smoke Test работают корректно.

Публикация Docker-образа в Container Registry
и автоматический Deployment в рамках данного дня
не выполнялись.
