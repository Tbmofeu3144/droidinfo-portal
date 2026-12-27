# Публикация DroidInfo на Render (бесплатный тестовый запуск)

## Что подготовлено
- Flask-сайт запускается через Gunicorn, а не встроенный dev-сервер.
- Render Blueprint находится в `render.yaml`.
- Проверка доступности: `/healthz`.
- Сохранён обратный отсчёт до 30 января 2027 года.
- В меню есть ссылка на `@DroidInfoSupportBot`.
- Добавлен Telegram webhook: `/telegram/webhook`.
- Токен бота не записан в проект — его нужно добавить в секретные переменные Render.

## Важное ограничение бесплатного тарифа
Бесплатный Render усыпляет сервис после периода без трафика. Его файловая система временная: SQLite и файлы, загруженные через админ-панель, могут исчезнуть при перезапуске, усыплении или новом деплое. Поэтому бесплатный тариф подходит для первой публичной демонстрации, но не для надёжного хранения релизов. До официального выпуска подключи постоянную БД и хранилище файлов либо перейди на тариф с постоянным диском.

## Публикация
1. Распакуй архив.
2. Создай репозиторий GitHub с названием `droidinfo-portal`.
3. Загрузи в него содержимое папки `droidinfo_portal` (файл `app.py` должен оказаться в корне репозитория, а не внутри ещё одной вложенной папки).
4. Открой https://dashboard.render.com/ и войди через GitHub.
5. Выбери **New → Blueprint** и подключи репозиторий `droidinfo-portal`.
6. Render найдёт `render.yaml`. Подтверди создание сервиса.
7. В процессе создания введи значение `ADMIN_PASSWORD` — придумай длинный уникальный пароль. Не используй пароль от других аккаунтов.
8. Для Telegram укажи `TELEGRAM_BOT_TOKEN` (секрет от BotFather) и `TELEGRAM_WEBHOOK_SECRET` (придумай случайную строку из латинских букв и цифр, минимум 32 символа). Не добавляй токен в GitHub или в файлы проекта.
9. Дождись статуса Live и открой адрес `https://droidinfo-portal.onrender.com` (точный адрес Render покажет в панели).

## Подключение Telegram webhook после публикации
После того как Render покажет окончательный URL сайта, открой PowerShell на своём компьютере и выполни команду ниже, заменив значения локально. Не присылай токен в чат и не публикуй команду с токеном в скриншотах или GitHub:

```powershell
$token = Read-Host "Вставь токен BotFather"
$secret = Read-Host "Вставь TELEGRAM_WEBHOOK_SECRET"
$site = Read-Host "Вставь URL сайта Render, например https://droidinfo-portal.onrender.com"
$body = @{ url = "$site/telegram/webhook"; secret_token = $secret } | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri "https://api.telegram.org/bot$token/setWebhook" -ContentType "application/json" -Body $body
```

Успешный ответ Telegram должен содержать `ok: True`. После этого открой `@DroidInfoSupportBot`, отправь `/start` и проверь создание тестового обращения. Администраторский Telegram ID уже указан в конфигурации как `8708664534`.

## Команды администратора в Telegram
- `/tickets` — список открытых обращений.
- `/reply НОМЕР текст ответа` — ответ пользователю.
- `/close НОМЕР` — закрыть обращение.

## Админ-панель сайта
- Адрес: `https://ТВОЙ-АДРЕС.onrender.com/admin`
- Пароль: значение `ADMIN_PASSWORD`, заданное в Render.

## Локальный запуск на Windows
Запусти `run_windows.bat`. Он создаст виртуальное окружение, установит зависимости и запустит сайт.


## Настройка нового входа Google (ветка apple-redesign)

Перед публикацией редизайна настрой OAuth в Google Cloud Console:

1. Создай OAuth client ID типа **Web application**.
2. Добавь разрешённые origins: `https://droidinfo.cc` и, если нужен тест Render, `https://droidinfo-portal.onrender.com`.
3. Добавь redirect URI: `https://droidinfo.cc/auth/google/callback` и тестовый Render URI `https://droidinfo-portal.onrender.com/auth/google/callback`.
4. В Render → Environment добавь секреты `GOOGLE_CLIENT_ID` и `GOOGLE_CLIENT_SECRET`. Не добавляй их в GitHub или код.
5. Для закрытия админки по дополнительному адресу установи `ADMIN_PATH=/secret-admin` (это не заменяет пароль).
6. Для ограничения админки конкретным Google-аккаунтом установи `ADMIN_GOOGLE_EMAIL` с адресом владельца.

Сайт и загрузки требуют Google-входа. Админ-панель дополнительно требует пароль администратора. Без OAuth credentials вход намеренно не работает, поэтому не публикуй эту ветку до настройки переменных.
