// Подготовка проекта Razed к сборке.
//
// Запуск из папки app:   dart run tool/setup.dart
//
// Что делает скрипт:
//  1. Создаёт платформенные папки android/ и windows/ (flutter create).
//  2. Разрешает приложению выход в интернет на Android и даёт ему имя «Razed».
//  3. Задаёт заголовок окна на Windows.
//  4. Скачивает зависимости и генерирует иконки.
import 'dart:io';

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Запустите скрипт из папки app (там, где pubspec.yaml).');
    exit(1);
  }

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
    stdout.writeln('! Иконки не сгенерированы — приложение соберётся со стандартной иконкой Flutter.');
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
          '    <application',
    );
  }
  xml = xml.replaceFirst(RegExp(r'android:label="[^"]*"'), 'android:label="Razed"');
  if (!xml.contains('usesCleartextTraffic')) {
    xml = xml.replaceFirst(
      'android:label="Razed"',
      'android:label="Razed"\n        android:usesCleartextTraffic="true"',
    );
  }
  file.writeAsStringSync(xml);
  stdout.writeln('✓ Android: разрешён интернет, имя приложения — Razed');
}

void _patchWindowsTitle() {
  final file = File('windows/runner/main.cpp');
  if (!file.existsSync()) {
    stderr.writeln('! Не найден $file');
    return;
  }
  final src = file.readAsStringSync().replaceAll('L"razed"', 'L"Razed"');
  file.writeAsStringSync(src);
  stdout.writeln('✓ Windows: заголовок окна — Razed');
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
