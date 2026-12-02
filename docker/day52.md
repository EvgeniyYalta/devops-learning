
# День 52 — GitHub Actions: Reusable Workflows

## Цель дня

Освоить создание и использование переиспользуемых
GitHub Actions workflows, интегрировать отдельный
workflow в существующий CI pipeline без нарушения
правил защиты основной ветки.

### Практика 1. Проверка существующей конфигурации

Проверено состояние локального репозитория,
содержимое существующего CI pipeline и наличие
переиспользуемых workflows.

```bash
git status --short # Проверка изменений
git branch --show-current # Проверка текущей ветки
git log -1 --oneline # Проверка последнего коммита
head -n 45 .github/workflows/first-ci.yml # Просмотр конфигурации CI
grep -nE 'concurrency|cancel-in-progress' .github/workflows/first-ci.yml # Проверка concurrency
ls -la .github/workflows/ # Просмотр существующих workflows
grep -Rn 'workflow_call' .github/workflows/ # Поиск reusable workflows
grep -RiEn 'reusable|workflow_call' docker/ --include='day*.md' # Проверка документации
```

Результат:

- Репозиторий находился в чистом состоянии.
- Concurrency уже был настроен ранее.
- Переиспользуемые workflows отсутствовали.
- Повторное изучение существующей конфигурации не потребовалось.

### Практика 2. Создание Reusable Workflow

Создана отдельная рабочая ветка:

```bash
git switch -c day52-reusable-workflow # Создание рабочей ветки
nano .github/workflows/reusable-check.yml # Создание reusable workflow
cat .github/workflows/reusable-check.yml # Проверка содержимого
```

В новом workflow настроены:

- workflow_call — возможность вызова другим workflow.
- permissions: contents: read — минимальные разрешения.
- runs-on: ubuntu-latest — среда выполнения.
- timeout-minutes: 5 — ограничение времени выполнения.
- reusable-check — отдельное задание.
- Check runner — проверка среды выполнения.
- uname -a — получение информации о системе.

Результат: создан самостоятельный переиспользуемый workflow.

### Практика 3. Интеграция Reusable Workflow в CI

В существующий first-ci.yml добавлено задание
call-reusable-check, вызывающее reusable-check.yml.

```bash
nano .github/workflows/first-ci.yml # Изменение основного workflow
tail -n 25 .github/workflows/first-ci.yml # Проверка добавленного задания
git diff --check # Проверка пробельных ошибок
git diff -- .github/workflows/first-ci.yml # Просмотр изменений
git status --short # Проверка изменённых файлов
git add .github/workflows/first-ci.yml .github/workflows/reusable-check.yml # Подготовка файлов
git diff --cached --check # Проверка подготовленных изменений
git diff --cached --stat # Просмотр статистики изменений
git commit -m "Day 52: Add reusable GitHub Actions workflow" # Создание коммита
git push -u origin day52-reusable-workflow # Отправка рабочей ветки
```

Создан Pull Request #10.

Первоначальный коммит: 6def301.

Существующие обязательные CI-проверки сохранены.

### Практика 4. Диагностика ошибки YAML и восстановление CI

При первоначальном запуске workflow обнаружена ошибка:

Unexpected value 'call-reusable-check'

GitHub Actions указал на строку 223,
столбец 5 файла first-ci.yml.

Причина: неправильный уровень отступов YAML.
Новое задание оказалось вложенным в предыдущее задание.

Исправлен уровень вложенности call-reusable-check.
Задание размещено непосредственно внутри jobs.

```bash
nano .github/workflows/first-ci.yml # Исправление отступов YAML
tail -n 10 .github/workflows/first-ci.yml | cat -A # Проверка структуры и отступов
git diff --check # Проверка пробельных ошибок
git diff -- .github/workflows/first-ci.yml # Проверка исправления
git add .github/workflows/first-ci.yml # Подготовка исправления
git commit -m "Day 52: Fix reusable workflow indentation" # Фиксация исправления
git push # Отправка исправления в существующий Pull Request
```

Коммит исправления: 752b784.

После исправления GitHub Actions повторно запустил CI.

Результат:

- basic-check — Success.
- validation — Success.
- matrix-check (testing, 3.11) — Success.
- matrix-check (testing, 3.12) — Success.
- matrix-check (staging, 3.12) — Success.
- call-reusable-check / reusable-check — Success.
- staging-check — Skipped.

Все пять обязательных проверок пройдены.
Новый reusable workflow также успешно выполнен.

### Практика 5. Завершение Pull Request и итоговая проверка

Pull Request #10 успешно объединён с веткой main.

После объединения автоматически запущен CI pipeline.

Результаты запуска:

- Workflow run: #102.
- Merge commit: 602bf39.
- Status: Success.
- Duration: 28 секунд.
- Успешных заданий: 6.
- Пропущенных заданий: 1.
- Артефактов: 1.

Выполнена синхронизация локального репозитория.

```bash
git switch main # Возвращение в основную ветку
git pull --ff-only # Синхронизация с GitHub
git branch -d day52-reusable-workflow # Удаление локальной рабочей ветки
git fetch --prune # Очистка устаревших ссылок
git status # Проверка состояния репозитория
git log -4 --oneline # Проверка истории коммитов
ls -la .github/workflows/ # Проверка наличия workflows
```

Рабочая директория чистая.
Локальная ветка main синхронизирована с origin/main.

## Созданные файлы

- .github/workflows/reusable-check.yml
- docker/day52.md

## Изменённые файлы

- .github/workflows/first-ci.yml

## Изученные технологии и механизмы

- Reusable Workflows.
- workflow_call.
- Вызов workflow через jobs.<job_id>.uses.
- Разделение CI pipeline на отдельные workflows.
- Минимальные разрешения GitHub Actions.
- Диагностика ошибок структуры YAML.
- Исправление CI через существующий Pull Request.
- Интеграция новых заданий в защищённый CI pipeline.

## Итог дня

Создан и успешно интегрирован первый переиспользуемый
GitHub Actions workflow.

Освоен механизм вызова одного workflow из другого.
Получен практический опыт диагностики и исправления
ошибок вложенности YAML.

Существующие правила защиты ветки main и обязательные
CI-проверки сохранены.

Новый reusable workflow успешно выполняется как при
проверке Pull Request, так и после объединения с main.

Все пять практик выполнены успешно.

