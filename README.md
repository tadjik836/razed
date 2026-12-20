# Razed

Минималистичный кроссплатформенный браузер для Windows и Android (курсовой проект) + сайт проекта с демо и презентацией.

- `app/` — приложение на Flutter (Dart), движок страниц: Android WebView / Edge WebView2. Инструкция по сборке APK и EXE — в `app/README.md`.
- `site/` — статический сайт (HTML/CSS/JS), публикуется на Netlify.

## Локально
- Сайт: `netlify dev --port 8889` или любой статический сервер в `site/`.
- Приложение: `cd app && dart run tool/setup.dart && flutter run`.

## Что осталось
См. PLAN.md: стили и скрипт для слайдов презентации, проверка сборки на реальном устройстве.
