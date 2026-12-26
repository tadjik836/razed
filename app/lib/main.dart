import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'app_state.dart';
import 'browser_screen.dart';
import 'themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // На Windows убираем стандартную системную рамку/полосу заголовка,
  // чтобы вкладки и кнопки управления окном находились в одной верхней строке.
  if (!kIsWeb && Platform.isWindows) {
    await windowManager.ensureInitialized();
    const options = WindowOptions(
      title: 'Raze',
      minimumSize: Size(480, 600),
      center: true,
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  final state = AppState();
  await state.load();
  runApp(RazedApp(state: state));
}

class RazedApp extends StatelessWidget {
  const RazedApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: 'Raze',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(state.palette),
          home: const BrowserScreen(),
        ),
      ),
    );
  }
}
