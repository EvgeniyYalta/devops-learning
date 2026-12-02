# День 51 — GitHub Actions: CI Failure and Recovery

## Цель

Научиться проверять блокировку слияния Pull Request при ошибках обязательных CI-проверок, диагностировать сбои и восстанавливать работоспособность CI pipeline.

### Практика 1. Проверка существующей конфигурации

- Проверено состояние локального репозитория.
- Проверена актуальность ветки main.
- Изучена существующая конфигурация `.github/workflows/first-ci.yml`.
- Определены обязательные проверки и зависимости между заданиями.
- Изучен шаг Test Bash file checker.

### Практика 2. Создание намеренной ошибки CI

Создана отдельная тестовая ветка:

```bash
git switch -c day51-ci-failure-test # Создание тестовой ветки
nano .github/workflows/first-ci.yml # Редактирование workflow
```

В шаге Test Bash file checker изменено ожидаемое значение результата проверки.

Исходная проверка:

```bash
echo "$output" | grep -q "OK: file exists"
```

Ошибочная проверка:

```bash
echo "$output" | grep -q "OK: intentional failure"
```

Проверены внесённые изменения:

```bash
git diff --check # Проверка форматирования
git diff -- .github/workflows/first-ci.yml # Просмотр изменений
git status --short # Проверка состояния файлов
```

### Практика 3. Проверка блокировки Merge при ошибке CI

```bash
git add .github/workflows/first-ci.yml # Добавление изменений
git commit -m "Day 51: Introduce intentional CI failure" # Создание коммита с ошибкой
git push -u origin day51-ci-failure-test # Публикация тестовой ветки
```

Создан Pull Request №8 в ветку main.

Коммит: `00cde64`.

Результаты запуска CI №95:

| Проверка | Результат |
|---|---|
| basic-check | Failure |
| validation | Skipped |
| staging-check | Skipped |
| matrix-check (testing, 3.11) | Success |
| matrix-check (testing, 3.12) | Success |
| matrix-check (staging, 3.12) | Success |

Кнопка Merge pull request заблокирована.

Подтверждена работоспособность Ruleset и обязательных статусных проверок.

### Практика 4. Исправление ошибки и восстановление CI

Восстановлено исходное условие проверки Bash-скрипта.

```bash
nano .github/workflows/first-ci.yml # Исправление workflow
git diff --check # Проверка форматирования
git diff -- .github/workflows/first-ci.yml # Проверка исправления
git status --short # Проверка изменённых файлов
git add .github/workflows/first-ci.yml # Добавление исправления
git commit -m "Day 51: Fix intentional CI failure" # Фиксация исправления
git push # Публикация исправления
```

Коммит: `e4a9658`.

Pull Request №8 автоматически обновлён.

Результаты запуска CI №96:

- Пять успешных проверок.
- Одно пропущенное условное задание staging-check.
- Все обязательные проверки пройдены.
- Кнопка Merge pull request разблокирована.
- Конфигурация workflow полностью восстановлена.

### Практика 5. Завершение Pull Request и итоговая проверка CI

Pull Request №8 успешно объединён с веткой main.

Merge-коммит: `d46ff22`.

Результаты итогового запуска CI №97:

- Статус: Success.
- Продолжительность: 17 секунд.
- CI автоматически запущен после слияния.

Выполнена синхронизация локального репозитория:

```bash
git switch main # Переход в основную ветку
git pull --ff-only # Получение изменений
git branch -d day51-ci-failure-test # Удаление локальной тестовой ветки
git fetch --prune # Очистка устаревших ссылок
git branch -a # Проверка списка веток
git status # Проверка состояния репозитория
git log -4 --oneline # Проверка истории коммитов
```

Локальная ветка main синхронизирована с origin/main. Рабочая директория чистая.

## Итог дня

Освоены:

- Намеренное моделирование ошибки CI.
- Проверка обязательных статусных проверок.
- Блокировка Merge при неуспешном CI.
- Анализ зависимостей между jobs.
- Исправление ошибок workflow.
- Автоматический повторный запуск CI при обновлении Pull Request.
- Восстановление возможности слияния после исправления ошибки.
- Безопасная работа с защищённой веткой main.
- Очистка тестовых веток после слияния.

## Созданные и изменённые файлы

- `.github/workflows/first-ci.yml` — временно изменён для тестирования ошибки, затем полностью восстановлен.
- `docker/day51.md` — документация всех практик дня.

## Результат

Подтверждён полный цикл CI Failure and Recovery:

Failure → Merge blocked → Fix → CI Success → Merge allowed → Merge → CI Success.

Защита основной ветки и обязательные CI-проверки работают корректно.
