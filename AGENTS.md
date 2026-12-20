# AGENTS

- `app/` — Flutter-приложение. Состояние в `lib/app_state.dart` (ChangeNotifier + InheritedNotifier `AppScope`, без сторонних state-менеджеров). Цвета только из `lib/themes.dart`. Платформенные папки android/windows НЕ хранятся в репо — их создаёт `tool/setup.dart` (flutter create + патчи манифеста/заголовка).
- `site/` — статический сайт без сборки (publish = "site" в netlify.toml). Темы сайта в `site/assets/themes.js` дублируют `app/lib/themes.dart` — меняйте синхронно.
- Весь UI-текст на русском.
- Незавершённое — в PLAN.md (слайды: нужны `site/assets/slides.css` и `slides.js`, разметка уже в `site/slides/index.html`).
