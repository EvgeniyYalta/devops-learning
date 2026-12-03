# Минимальный образ с curl для HTTP-проверок
FROM alpine:3.20

# Устанавливаем curl
RUN apk add --no-cache curl

# Копируем исполняемый файл приложения из исходного образа
COPY --from=hashicorp/http-echo:1.0.0 /http-echo /http-echo

# Запускаем приложение
ENTRYPOINT ["/http-echo"]
