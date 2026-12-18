# Blue-Green деплой без простоя (Jenkins + Docker + Nginx)

## Архитектура
```mermaid
flowchart LR
  Git -->|pollSCM| Jenkins
  Jenkins -->|test, build, deploy| Docker
  User[Пользователь] --> Nginx
  Nginx -->|активное| Blue[app-blue]
  Nginx -.->|неактивное| Green[app-green]
```

Этапы: Test → Build → Deploy (в неактивный цвет) → Health check → Switch.

## Требования
Jenkins (плагины Pipeline и Git), Docker, bash. Пользователь Jenkins должен иметь доступ к Docker.
Порт 8090 свободен и не совпадает с портом Jenkins. Меняется через `HOST_PORT` в `Jenkinsfile`; после смены выполнить `docker rm -f bg-nginx`.

## Запуск
1. Jenkins → New Item → Pipeline.
2. Definition: *Pipeline script from SCM*, SCM: Git, указать URL репозитория, ветка `*/main`, Script Path: `Jenkinsfile`.
3. Нажать **Build Now** (первый запуск регистрирует параметры и опрос Git).
4. Открыть http://localhost:8090/

## Демонстрация
В отдельном терминале: `bash scripts/demo.sh`

| Шаг | Действие | Ожидаемый результат |
|---|---|---|
| 1 | Build Now | `version=1.0 color=blue` |
| 2 | Изменить `app/VERSION` на 2.0, `git push` | `version=2.0 color=green`, ошибок 0 |
| 3 | *Build with Parameters* с галочкой `BREAK_APP` | Health check падает, остаётся 2.0 |
| 4 | Изменить `app/VERSION` на 3.0, `git push` | `version=3.0 color=blue` |
| 5 | Build Now без изменений | та же версия, цвет меняется, конфликтов нет |

## Почему эти инструменты
- **Jenkins**: автоматический запуск по изменению в Git, видимые стадии и логи.
- **Docker**: два изолированных окружения из одного образа, тесты без установки Python на сервер.
- **Nginx**: переключение через `reload`, старые соединения дорабатывают.

## Ограничения и что улучшить
- Доступ к Docker даёт Jenkins фактически права администратора хоста.
- Один Nginx и один хост остаются точкой отказа.
- Health check проверяет только `/health`, а не бизнес-сценарии.
- Образы хранятся локально; можно добавить registry и очистку старых.
- После переключения нет автоматического мониторинга.
