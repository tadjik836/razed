// Подготовка проекта Raze к сборке.
//
// Запуск из папки app:   dart run tool/setup.dart
//
// Что делает скрипт:
//  1. Создаёт платформенные папки android/ и windows/ (flutter create), сохраняя готовые иконки.
//  2. Разрешает приложению выход в интернет и сохранения в «Загрузки» на Android, задаёт имя «Raze».
//  3. Задаёт заголовок окна на Windows.
//  4. Скачивает зависимости и обновляет иконки (app_icon.ico и mipmap-*/ic_launcher.png).
import 'dart:io';

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Запустите скрипт из папки app (там, где pubspec.yaml).');
    exit(1);
  }

  // Сохраняем предварительно сгенерированные иконки на случай, если flutter create их затронет
  final savedIco = File('windows/runner/resources/app_icon.ico');
  final savedIcoBytes = savedIco.existsSync() ? savedIco.readAsBytesSync() : null;

  await _run('flutter', [
    'create',
    '--project-name', 'razed',
    '--org', 'com.razed',
    '--platforms', 'android,windows',
    '.',
  ]);

  _patchAndroidManifest();
  _patchWindowsTitle();

  await _run('flutter', ['pub', 'get']);

  final iconsOk = await _run('dart', ['run', 'flutter_launcher_icons'], required: false);
  if (!iconsOk) {
    if (savedIcoBytes != null) {
      savedIco.parent.createSync(recursive: true);
      savedIco.writeAsBytesSync(savedIcoBytes);
      stdout.writeln('✓ Восстановлена готовая иконка windows/runner/resources/app_icon.ico');
    } else {
      stdout.writeln('! Иконки не сгенерированы — проверьте assets/icon.png.');
    }
  }

  stdout.writeln('''

Готово! Теперь можно собирать:
  Android (APK):  flutter build apk --release
  Windows (EXE):  flutter build windows --release
Или запустить для проверки:  flutter run
''');
}

void _patchAndroidManifest() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) {
    stderr.writeln('! Не найден $file');
    return;
  }
  var xml = file.readAsStringSync();

  if (!xml.contains('android.permission.INTERNET')) {
    xml = xml.replaceFirst(
      '<application',
      '<uses-permission android:name="android.permission.INTERNET"/>\n'
          '    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>\n'
          '    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="28"/>\n'
          '    <application',
    );
  } else if (!xml.contains('WRITE_EXTERNAL_STORAGE')) {
    xml = xml.replaceFirst(
      '<application',
      '<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="28"/>\n'
          '    <application',
    );
  }
  xml = xml.replaceFirst(RegExp(r'android:label="[^"]*"'), 'android:label="Raze"');
  if (!xml.contains('usesCleartextTraffic')) {
    xml = xml.replaceFirst(
      'android:label="Raze"',
      'android:label="Raze"\n        android:usesCleartextTraffic="true"',
    );
  }
  file.writeAsStringSync(xml);
  stdout.writeln('✓ Android: разрешён интернет и загрузки, имя приложения — Raze');
}

void _patchWindowsTitle() {
  final file = File('windows/runner/main.cpp');
  if (!file.existsSync()) {
    stderr.writeln('! Не найден $file');
    return;
  }
  final src = file.readAsStringSync().replaceAll('L"razed"', 'L"Raze"');
  file.writeAsStringSync(src);
  stdout.writeln('✓ Windows: заголовок окна — Raze');
}

Future<bool> _run(String cmd, List<String> args, {bool required = true}) async {
  stdout.writeln('\n> $cmd ${args.join(' ')}');
  final process = await Process.start(cmd, args, runInShell: true, mode: ProcessStartMode.inheritStdio);
  final code = await process.exitCode;
  if (code != 0 && required) {
    stderr.writeln('Команда завершилась с ошибкой ($code).');
    exit(code);
  }
  return code == 0;
}
