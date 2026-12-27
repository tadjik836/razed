import 'dart:ui';

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'browser_screen.dart';
import 'themes.dart';

class _RazeScrollBehavior extends MaterialScrollBehavior {
  const _RazeScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.unknown,
      };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
          scrollBehavior: const _RazeScrollBehavior(),
          theme: buildTheme(state.palette),
          home: const BrowserScreen(),
        ),
      ),
    );
  }
}
