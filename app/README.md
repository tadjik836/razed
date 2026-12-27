# Razed — браузер для Windows и Android

Минималистичный браузер с вкладками, закладками, историей и шестью темами оформления.
Один и тот же код на **Flutter (Dart)** собирается в APK для Android и в EXE для Windows.

| Платформа | Чем отображаются сайты |
|-----------|------------------------|
| Android   | Системный Android WebView (Chromium) |
| Windows   | Microsoft Edge WebView2 (Chromium) |

## Что умеет

- Вкладки: полоса сверху на Windows, список-шторка на Android
- Умная адресная строка: адрес сайта открывается, обычный текст ищется
- Поисковик на выбор: Google, Яндекс, DuckDuckGo, Bing
- Закладки (звёздочка у адреса) и история с поиском по дате
- 6 тем: Графит, Бумага, Полночь, Глубина, Мох, Песок
- Стартовая страница с быстрыми ссылками
- Горячие клавиши на Windows: `Ctrl+T`, `Ctrl+W`, `Ctrl+L`, `F5`, `Alt+←/→`, `Ctrl+Tab`
- Кнопка «Назад» на Android работает как в обычном браузере

## Как собрать

### 1. Установить инструменты (один раз)

1. **Flutter SDK** — https://docs.flutter.dev/get-started/install/windows
   (распаковать, добавить `flutter\bin` в PATH, проверить командой `flutter doctor`).
2. **Для Android:** Android Studio (ставит Android SDK). После установки выполнить
   `flutter doctor --android-licenses` и согласиться со всеми лицензиями.
3. **Для Windows:** Visual Studio 2022 (Community, бесплатно) с набором
   **«Разработка классических приложений на C++»**.
4. **NuGet** (нужен движку WebView2 при сборке под Windows):
   `winget install Microsoft.NuGet`

Проверка: `flutter doctor` — галочки должны стоять у Flutter, Android toolchain и Visual Studio.

### 2. Подготовить проект (один раз)

```bash
cd app
dart run tool/setup.dart
```

Скрипт создаст папки `android/` и `windows/`, разрешит приложению выход в интернет,
назовёт его «Razed» и сгенерирует иконки.

### 3. Собрать

```bash
# Android — готовый файл: build/app/outputs/flutter-apk/app-release.apk
flutter build apk --release

# Windows — готовая программа: build/windows/x64/runner/Release/razed.exe
flutter build windows --release
```

APK можно скинуть на телефон и установить (разрешите установку из неизвестных источников).
Для Windows копируйте **всю папку** `Release` — рядом с `razed.exe` лежат нужные ему библиотеки.
На Windows 10/11 движок WebView2 обычно уже установлен; если нет — его можно скачать
с сайта Microsoft («WebView2 Runtime»).

Чтобы просто запустить и посмотреть: `flutter run` (выберет подключённый телефон, эмулятор или Windows).

### Сборка без установки инструментов

Если залить репозиторий на GitHub, файл `.github/workflows/build.yml` сам соберёт
APK и Windows-версию — их можно скачать во вкладке **Actions → Artifacts**.

## Структура кода

```
lib/
  main.dart            точка входа, подключение темы
  app_state.dart       состояние: вкладки, закладки, история, настройки
  themes.dart          6 цветовых тем
  url_utils.dart       адрес или поисковый запрос
  browser_screen.dart  главный экран (раскладка для ПК и для телефона)
  widgets/
    address_bar.dart   адресная строка
    tab_strip.dart     полоса вкладок (Windows)
    tab_view.dart      веб-страница и стартовая страница
    menu.dart          меню, вкладки, закладки, история, настройки
    common.dart        кнопки, логотип, значки сайтов
tool/setup.dart        подготовка проекта к сборке
test/                  тесты разбора адресной строки
```

## Частые проблемы

- **`flutter` не найден** — не добавлен `flutter\bin` в PATH, перезапустите терминал.
- **Ошибка про NuGet при сборке Windows** — установите NuGet (шаг 1.4) и перезапустите терминал.
- **Ошибка Gradle / Java** — в Android Studio откройте папку `app/android` один раз, дождитесь синхронизации, затем повторите сборку.
- **Сайты не открываются в APK** — запустите `dart run tool/setup.dart` ещё раз: он добавляет разрешение на интернет.
