
# День 53 — GitHub Actions: Reusable Workflow Inputs and Outputs

## Цель дня

Освоить передачу входных параметров в переиспользуемые
workflow, формирование выходных значений и получение
результатов в зависимых заданиях CI.

## Выполненные практики

### Практика 1. Проверка существующей конфигурации

Проверили состояние локального репозитория:

- git status --short
- git branch --show-current
- git log -1 --oneline

Изучили существующие файлы:

- .github/workflows/first-ci.yml
- .github/workflows/reusable-check.yml

Проверили наличие workflow_call, inputs и outputs.

Установили, что reusable workflow уже существует,
но не принимает входные параметры и не возвращает
выходные значения.

Создали рабочую ветку:

day53-reusable-inputs-outputs

### Практика 2. Добавление входных параметров

В reusable-check.yml добавили обязательный входной
параметр environment строкового типа.

```yaml
on:
  workflow_call:
    inputs:
      environment:
        description: "Target environment"
        required: true
        type: string
```

Передали входной параметр в переменную окружения:

```yaml
env:
  TARGET_ENV: ${{ inputs.environment }}
```

Добавили вывод значения в лог:

```bash
echo "Target environment: $TARGET_ENV"
```

В first-ci.yml настроили передачу параметра:

```yaml
  call-reusable-check:
    uses: ./.github/workflows/reusable-check.yml
    with:
      environment: testing
```

Изучили назначение:

- workflow_call
- inputs
- required
- type
- with
- inputs context

### Практика 3. Формирование выходных значений

Добавили шаг Export result:

```yaml
      - name: Export result
        id: export_result
        run: |
          echo "status=success" >> "$GITHUB_OUTPUT"
```

Настроили выходное значение задания:

```yaml
    outputs:
      result: ${{ steps.export_result.outputs.status }}
```

Настроили выходное значение reusable workflow:

```yaml
    outputs:
      check_result:
        description: "Reusable workflow result"
        value: ${{ jobs.reusable-check.outputs.result }}
```

Изучили три уровня передачи выходных значений:

1. Step Output.
2. Job Output.
3. Workflow Output.

Цепочка передачи результата:

GITHUB_OUTPUT
-> steps.export_result.outputs.status
-> jobs.reusable-check.outputs.result
-> workflow_call.outputs.check_result

### Практика 4. Получение и проверка результата

В first-ci.yml добавили зависимое задание:

```yaml
  verify-reusable-result:
    runs-on: ubuntu-latest
    timeout-minutes: 5
    needs: call-reusable-check

    steps:
      - name: Verify reusable workflow result
        env:
          CHECK_RESULT: ${{ needs.call-reusable-check.outputs.check_result }}
        run: |
          echo "Reusable workflow result: $CHECK_RESULT"

          if [ "$CHECK_RESULT" != "success" ]; then
            echo "ERROR: Unexpected reusable workflow result"
            exit 1
          fi

          echo "Reusable workflow result verified"
```

Изучили:

- Зависимости между заданиями через needs.
- Получение outputs другого задания.
- Передачу результата в переменную окружения.
- Проверку значения средствами Bash.
- Завершение задания с ошибкой через exit 1.

Настроили автоматическую проверку результата
переиспользуемого workflow.

### Практика 5. Проверка CI и Merge

Проверили изменения:

```bash
git diff --check
git diff --stat
git status --short
```

Добавили изменённые файлы в Git:

```bash
git add .github/workflows/first-ci.yml .github/workflows/reusable-check.yml
git diff --cached --check
git diff --cached --stat
```

Создали коммит:

6dc3f94 Day 53: Reusable workflow inputs and outputs

Отправили рабочую ветку:

```bash
git push -u origin day53-reusable-inputs-outputs
```

Создали Pull Request #12.

Результаты CI запуска #108:

- 7 успешных заданий.
- 1 пропущенное задание.
- 0 ошибок.
- Все обязательные проверки пройдены.

Проверили логи reusable workflow:

```text
Reusable workflow started
Target environment: testing
Reusable workflow completed
```

Подтвердили экспорт выходного значения:

```text
status=success
Set output 'result'
```

Проверили логи зависимого задания:

```text
Reusable workflow result: success
Reusable workflow result verified
```

Выполнили Merge Pull Request #12.

Merge commit: 8b7ff39

Проверили итоговый запуск CI #109 в ветке main:

- Status: Success.
- Duration: 25 seconds.
- Successful jobs: 7.
- Skipped jobs: 1.
- Failed jobs: 0.
- Artifact: bash-test-report.
- Artifact size: 277 bytes.

Синхронизировали локальный репозиторий:

```bash
git switch main
git pull --ff-only
git branch -d day53-reusable-inputs-outputs
git fetch --prune
git status
git log -4 --oneline
ls -la .github/workflows/
```

Подтвердили чистое рабочее дерево и соответствие
локальной ветки main удалённой ветке origin/main.

## Изменённые файлы

- .github/workflows/first-ci.yml
- .github/workflows/reusable-check.yml

## Изученные технологии

- GitHub Actions Reusable Workflows.
- workflow_call inputs.
- workflow_call outputs.
- Step Outputs.
- Job Outputs.
- Workflow Outputs.
- GITHUB_OUTPUT.
- Inputs context.
- Needs context.
- Передача переменных окружения.
- Проверка результатов средствами Bash.
- Интеграция reusable workflow в CI pipeline.

## Итог дня

Настроен переиспользуемый workflow с поддержкой
входных параметров и выходных значений.

Реализована передача данных между workflow,
заданиями и отдельными шагами.

Добавлена автоматическая проверка возвращаемого
результата в зависимом задании.

Все изменения успешно интегрированы в основную
ветку через Pull Request.

Работоспособность CI подтверждена.

