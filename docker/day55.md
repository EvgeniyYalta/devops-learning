# День 55 — GitHub Container Registry (GHCR)

Дата: 03.12.2026

## Цель дня

Освоить полный цикл ручной публикации Docker-образов
в GitHub Container Registry, управление версиями образов,
авторизацию, скачивание и проверку работоспособности
приложения из удалённого реестра.

## Изученные технологии

- Docker Engine
- Docker Registry
- GitHub Container Registry (GHCR)
- GitHub Packages
- Personal Access Token (PAT)
- Docker Image Tag
- Docker Image Digest
- HTTP Smoke Test
- Git Workflow
- Pull Request

## Практика 1. Проверка существующей конфигурации

Перед началом работы проверили состояние репозитория,
версию Docker и существующие Docker-образы.

### Проверка Git

```bash
git status
git log -3 --oneline
```

Результат:

- Текущая ветка: main.
- Локальная ветка синхронизирована с origin/main.
- Рабочая директория чистая.
- День 54 успешно завершён.
- Последний merge commit: 396b3be.

### Проверка Docker

```bash
docker --version
sudo docker image ls
```

Установленная версия:

Docker version 29.8.1

### Проверка Dockerfile

```bash
cat docker/day54-docker-build/Dockerfile
```

Существующий Dockerfile:

```dockerfile
FROM alpine:3.20

RUN apk add --no-cache curl

COPY --from=hashicorp/http-echo:1.0.0 /http-echo /http-echo

ENTRYPOINT ["/http-echo"]
```

Для публикации использовали существующий Dockerfile,
созданный в рамках дня 54.

Новый Dockerfile не создавали.

### Результат

- Docker установлен и работоспособен.
- Репозиторий готов к работе.
- Dockerfile проверен.
- Существующая конфигурация сохранена.

## Практика 2. Авторизация в GitHub Container Registry

### Теория

Container Registry — хранилище Docker- и OCI-образов.

GitHub Container Registry позволяет:

- публиковать контейнерные образы;
- хранить различные версии приложений;
- управлять доступом к образам;
- скачивать образы на другие серверы;
- интегрировать публикацию с GitHub Actions;
- использовать приватные и публичные пакеты.

Адрес GitHub Container Registry:

```text
ghcr.io
```

### Авторизация

Для доступа к GHCR использовали Personal Access Token.

Основные разрешения:

- read:packages — скачивание пакетов;
- write:packages — публикация пакетов;
- delete:packages — удаление пакетов.

Разрешения необходимо предоставлять по принципу
минимально необходимых привилегий.

Команда авторизации:

```bash
sudo docker login ghcr.io -u EvgeniyYalta
```

В качестве пароля используется Personal Access Token,
а не обычный пароль от GitHub.

### Диагностика ошибок авторизации

При первоначальных попытках авторизации получили:

```text
Error response from daemon:
Get "https://ghcr.io/v2/": denied: denied
```

После корректного ввода токена авторизация
успешно завершилась:

```text
Login Succeeded
```

### Безопасность

Docker вывел предупреждение о хранении учётных
данных без шифрования:

```text
WARNING! Your credentials are stored unencrypted
in '/root/.docker/config.json'.
```

Причина использования данного пути — запуск Docker
через sudo.

Для безопасного хранения учётных данных рекомендуется
использовать Docker Credential Helper.

В процессе практики ранее раскрытый токен был отозван.

Значения токенов, пароли и содержимое конфигурации
с учётными данными в репозиторий не добавлялись.

### Результат

- Изучена авторизация в GHCR.
- Разобрана ошибка denied.
- Выполнен успешный Docker Login.
- Изучены требования безопасности при работе с PAT.

## Практика 3. Сборка и тегирование Docker-образа

### Сборка образа

```bash
sudo docker build \
  -t devops-backend:1.0 \
  docker/day54-docker-build
```

Параметры:

- docker build — сборка Docker-образа;
- -t — назначение имени и тега;
- devops-backend — имя образа;
- 1.0 — версия образа;
- docker/day54-docker-build — контекст сборки.

При сборке Docker использовал существующий Dockerfile
и ранее сохранённые слои Build Cache.

Сборка завершилась успешно.

### Тегирование образа для GHCR

Формат имени образа:

```text
ghcr.io/OWNER/IMAGE:TAG
```

Команда:

```bash
sudo docker tag \
  devops-backend:1.0 \
  ghcr.io/evgeniyyalta/devops-backend:1.0
```

Для имени пространства GHCR использовали нижний регистр.

### Проверка образов

```bash
sudo docker image ls | grep devops-backend
```

Результат:

```text
devops-backend:1.0
ghcr.io/evgeniyyalta/devops-backend:1.0
```

Оба тега ссылались на один Docker-образ.

Image ID:

```text
03d5df8ccc17
```

Размер на диске:

```text
31.6 MB
```

Content Size:

```text
10.1 MB
```

### Теория Docker Tag

Docker Tag является ссылкой на образ.

Команда docker tag не создаёт независимую копию
Docker-образа и не дублирует его слои.

Один образ может иметь несколько тегов.

Тег является изменяемой ссылкой и может указывать
на другой образ после повторной публикации.

### Результат

- Docker-образ успешно собран.
- Назначена версия 1.0.
- Создан тег для публикации в GHCR.
- Проверено совпадение Image ID.

## Практика 4. Публикация Docker-образа в GHCR

### Публикация

```bash
sudo docker push \
  ghcr.io/evgeniyyalta/devops-backend:1.0
```

Docker выполнил отправку слоёв образа
в удалённый Container Registry.

Все необходимые слои успешно опубликованы.

### Результат публикации

Имя образа:

```text
ghcr.io/evgeniyyalta/devops-backend:1.0
```

Digest:

```text
sha256:03d5df8ccc170a02994e44202a9fcb46ce179a026d2ee977f62280b7ff2c602e
```

### Теория Docker Digest

Digest — идентификатор содержимого, основанный
на криптографической хеш-функции.

В отличие от изменяемого тега, digest позволяет
ссылаться на конкретное содержимое манифеста
или индекса Docker-образа.

Использование digest позволяет:

- получать конкретную версию образа;
- проверять соответствие опубликованного содержимого;
- обеспечивать воспроизводимость развёртывания;
- снижать риск неожиданного изменения версии образа.

### Результат

- Выполнена ручная публикация Docker-образа.
- Образ успешно загружен в GHCR.
- Получен digest опубликованного образа.
- Создана версия пакета 1.0.

## Практика 5. Проверка пакета и привязка к репозиторию

После публикации проверили GitHub Packages
через веб-интерфейс GitHub.

### Проверка пакета

В разделе Packages появился пакет:

```text
devops-backend
```

Характеристики:

- Registry: GitHub Container Registry.
- Package: devops-backend.
- Version: 1.0.
- Visibility: Private.
- Latest: версия 1.0.

GitHub сформировал команду для скачивания:

```bash
docker pull ghcr.io/evgeniyyalta/devops-backend:1.0
```

### Привязка пакета к репозиторию

Изначально пакет не был связан с репозиторием.

Через интерфейс GitHub использовали:

```text
Connect Repository
```

Выбран репозиторий:

```text
EvgeniyYalta/devops-learning
```

После привязки на странице пакета появились:

- ссылка на репозиторий;
- README.md проекта;
- информация об участниках;
- информация об Issues.

Пакет сохранил приватный статус.

### Альтернативный способ привязки

GitHub также поддерживает привязку через OCI Label
в Dockerfile:

```dockerfile
LABEL org.opencontainers.image.source="https://github.com/EvgeniyYalta/devops-learning"
```

В рамках данной практики использовали ручную
привязку через веб-интерфейс.

Dockerfile для этого не изменяли.

### Результат

- Пакет найден в GitHub Packages.
- Проверена опубликованная версия 1.0.
- Проверен приватный статус пакета.
- Пакет связан с репозиторием devops-learning.

## Практика 6. GHCR Pull и HTTP Smoke Test

### Цель

Проверить, что опубликованный Docker-образ можно
скачать из удалённого реестра и запустить без
повторной сборки Dockerfile.

### Шаг 1. Проверка существующих контейнеров

```bash
sudo docker ps -a \
  --filter ancestor=devops-backend:1.0
```

```bash
sudo docker ps -a \
  --filter ancestor=ghcr.io/evgeniyyalta/devops-backend:1.0
```

Контейнеры, созданные на основе проверяемого
образа, отсутствовали.

### Шаг 2. Удаление локального образа

Удалили тег GHCR:

```bash
sudo docker image rm \
  ghcr.io/evgeniyyalta/devops-backend:1.0
```

Удалили оставшийся локальный тег:

```bash
sudo docker image rm devops-backend:1.0
```

Docker удалил локальную ссылку на образ.

Проверка:

```bash
sudo docker image ls | grep devops-backend
```

Вывод отсутствовал.

Удаление локального образа не удаляет образ,
опубликованный в удалённом Container Registry.

Принудительное удаление через -f не использовали.

### Шаг 3. Скачивание образа из GHCR

```bash
sudo docker pull \
  ghcr.io/evgeniyyalta/devops-backend:1.0
```

Результат:

```text
Status: Downloaded newer image
```

Некоторые слои уже присутствовали в локальном
хранилище Docker.

Проверили скачанный образ:

```bash
sudo docker image ls | grep devops-backend
```

### Проверка идентификатора и digest

```bash
sudo docker image inspect \
  --format 'ID={{.Id}} Digests={{.RepoDigests}}' \
  ghcr.io/evgeniyyalta/devops-backend:1.0
```

Digest скачанного образа:

```text
sha256:03d5df8ccc170a02994e44202a9fcb46ce179a026d2ee977f62280b7ff2c602e
```

Digest совпал с полученным при публикации.

Повторная сборка Dockerfile не потребовалась.

### Шаг 4. Запуск скачанного Docker-образа

Проверили доступность порта 8085:

```bash
sudo ss -lntp 'sport = :8085'
```

Порт был свободен.

Запустили контейнер:

```bash
sudo docker run -d \
  --name day55-ghcr-test \
  -p 127.0.0.1:8085:5678 \
  ghcr.io/evgeniyyalta/devops-backend:1.0 \
  -text="GHCR smoke test OK"
```

Параметры:

- -d — запуск контейнера в фоновом режиме;
- --name — имя контейнера;
- -p — публикация порта;
- 127.0.0.1 — локальный интерфейс сервера;
- 8085 — порт хоста;
- 5678 — порт приложения внутри контейнера;
- -text — аргумент приложения http-echo.

Публикация порта на loopback-интерфейсе ограничивает
прямой доступ к тестовому приложению с внешней сети.

### Проверка состояния контейнера

```bash
sudo docker ps --filter name=day55-ghcr-test
```

Контейнер успешно запущен.

Статус:

```text
Up
```

Публикация порта:

```text
127.0.0.1:8085->5678/tcp
```

### HTTP Smoke Test

```bash
curl -fsS http://127.0.0.1:8085
```

Параметры curl:

- -f — завершение с ошибкой при HTTP 400 и выше;
- -s — отключение индикатора выполнения;
- -S — отображение ошибок в silent-режиме.

Фактический ответ приложения:

```text
GHCR smoke test OK
```

### Проверка логов

```bash
sudo docker logs day55-ghcr-test
```

В логах подтверждено:

- HTTP-сервер слушает порт 5678;
- приложение обработало GET-запрос;
- HTTP-статус ответа: 200 OK.

Smoke Test успешно пройден.

### Шаг 5. Очистка тестового окружения

Остановили контейнер:

```bash
sudo docker stop day55-ghcr-test
```

Удалили контейнер:

```bash
sudo docker rm day55-ghcr-test
```

Проверили отсутствие контейнера:

```bash
sudo docker ps -a --filter name=day55-ghcr-test
```

Проверили освобождение порта:

```bash
sudo ss -lntp 'sport = :8085'
```

Проверили сохранение скачанного образа:

```bash
sudo docker image ls | grep devops-backend
```

Docker-образ сохранён для дальнейших практик.

### Результат

- Локальный образ удалён.
- Образ повторно скачан из GHCR.
- Digest успешно проверен.
- Контейнер запущен из скачанного образа.
- HTTP Smoke Test успешно пройден.
- Получен HTTP-статус 200 OK.
- Тестовый контейнер удалён.
- Порт 8085 освобождён.
- Docker-образ сохранён.

## Практика 7. Документирование и Git Workflow

Проверили состояние репозитория:

```bash
git status
git branch --show-current
git log -3 --oneline
```

Проверили отсутствие существующего журнала:

```bash
ls -l docker/day55.md
```

Создали отдельную ветку для документации:

```bash
git switch -c day55-documentation
```

Проверили текущую ветку:

```bash
git branch --show-current
git status --short
```

Создали журнал дня:

```bash
nano docker/day55.md
```

Документация оформлена в одном файле
со всеми выполненными практиками.

Дальнейший порядок завершения Git Workflow:

1. Проверка содержимого журнала.
2. Добавление файла в Git Index.
3. Проверка staged changes.
4. Создание коммита.
5. Публикация feature branch.
6. Создание Pull Request.
7. Проверка GitHub Actions.
8. Merge в защищённую ветку main.
9. Синхронизация локального репозитория.
10. Удаление завершённой feature branch.
11. Проверка чистоты рабочей директории.

Прямые изменения защищённой ветки main
не выполняются.

## Архитектура реализованного процесса

```text
Dockerfile
    |
    v
Docker Build
    |
    v
Docker Tag
    |
    v
Docker Push
    |
    v
GitHub Container Registry
    |
    v
Docker Pull
    |
    v
Digest Verification
    |
    v
Docker Run
    |
    v
HTTP Smoke Test
    |
    v
HTTP 200 OK
    |
    v
Cleanup
```

## Основные изученные команды

```bash
docker login
docker build
docker tag
docker push
docker pull
docker image ls
docker image inspect
docker image rm
docker run
docker ps
docker logs
docker stop
docker rm
curl -fsS
ss -lntp
```

## Полученные навыки

- Работа с удалённым Container Registry.
- Авторизация с использованием Personal Access Token.
- Диагностика ошибок авторизации.
- Версионирование Docker-образов.
- Тегирование образов для удалённого реестра.
- Публикация Docker-образов.
- Работа с приватными GitHub Packages.
- Привязка пакета к GitHub-репозиторию.
- Понимание различий между Tag и Digest.
- Скачивание опубликованных образов.
- Проверка digest.
- Запуск приложения без повторной сборки.
- Выполнение HTTP Smoke Test.
- Анализ логов контейнера.
- Очистка тестового окружения.
- Безопасная работа с учётными данными.
- Документирование технических практик.

## Созданные ресурсы

### GitHub Container Registry

```text
ghcr.io/evgeniyyalta/devops-backend:1.0
```

### GitHub Package

```text
devops-backend
Visibility: Private
Version: 1.0
```

### Документация

```text
docker/day55.md
```

### Git Branch

```text
day55-documentation
```

## Итог дня

Реализован и успешно протестирован полный цикл
ручной публикации Docker-образа в GitHub Container
Registry.

Подтверждена возможность скачивания опубликованного
образа, проверки digest и запуска приложения
без повторной сборки Dockerfile.

HTTP Smoke Test успешно пройден.

Приложение вернуло ожидаемый ответ:

```text
GHCR smoke test OK
```

HTTP-статус: 200 OK.

Тестовое окружение очищено.

Все технические практики дня выполнены.

Окончательное закрытие дня выполняется после
публикации документации через Pull Request,
успешного прохождения CI и синхронизации main.

## Следующий этап

День 56 — автоматическая публикация Docker-образов
в GitHub Container Registry через GitHub Actions.

Переход от ручного Docker Build, Tag и Push
к автоматизированному CI Pipeline.
