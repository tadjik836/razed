import 'package:flutter/material.dart';

/// Палитра одной темы Razed. Все экраны берут цвета только отсюда,
/// поэтому смена темы мгновенно перекрашивает весь браузер.
class RazedPalette {
  const RazedPalette({
    required this.id,
    required this.name,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
  });

  final String id;
  final String name;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceHigh;
  final Color text;
  final Color muted;
  final Color accent;
  final Color onAccent;

  bool get isDark => brightness == Brightness.dark;
}

const razedPalettes = <RazedPalette>[
  RazedPalette(
    id: 'graphite',
    name: 'Графит',
    brightness: Brightness.dark,
    background: Color(0xFF111113),
    surface: Color(0xFF19191C),
    surfaceHigh: Color(0xFF25252A),
    text: Color(0xFFEDEBE7),
    muted: Color(0xFF8D8A85),
    accent: Color(0xFFF0653F),
    onAccent: Color(0xFF16100D),
  ),
  RazedPalette(
    id: 'paper',
    name: 'Бумага',
    brightness: Brightness.light,
    background: Color(0xFFF3EFE7),
    surface: Color(0xFFFBF9F4),
    surfaceHigh: Color(0xFFE7E1D6),
    text: Color(0xFF1D1B18),
    muted: Color(0xFF7A746A),
    accent: Color(0xFFD9502C),
    onAccent: Color(0xFFFFF8F2),
  ),
  RazedPalette(
    id: 'void',
    name: 'Полночь',
    brightness: Brightness.dark,
    background: Color(0xFF050506),
    surface: Color(0xFF0C0C0E),
    surfaceHigh: Color(0xFF1A1A1E),
    text: Color(0xFFF2F2F0),
    muted: Color(0xFF77777C),
    accent: Color(0xFFE8E6E1),
    onAccent: Color(0xFF0C0C0E),
  ),
  RazedPalette(
    id: 'ocean',
    name: 'Глубина',
    brightness: Brightness.dark,
    background: Color(0xFF0B1620),
    surface: Color(0xFF102030),
    surfaceHigh: Color(0xFF1A3043),
    text: Color(0xFFE3EEF5),
    muted: Color(0xFF7E97A8),
    accent: Color(0xFF52B8D9),
    onAccent: Color(0xFF06141C),
  ),
  RazedPalette(
    id: 'moss',
    name: 'Мох',
    brightness: Brightness.dark,
    background: Color(0xFF111611),
    surface: Color(0xFF182018),
    surfaceHigh: Color(0xFF243024),
    text: Color(0xFFE6ECDD),
    muted: Color(0xFF8A9883),
    accent: Color(0xFFA8C96A),
    onAccent: Color(0xFF111611),
  ),
  RazedPalette(
    id: 'sand',
    name: 'Песок',
    brightness: Brightness.light,
    background: Color(0xFFEDE6DA),
    surface: Color(0xFFF7F2EA),
    surfaceHigh: Color(0xFFDDD3C2),
    text: Color(0xFF2A241C),
    muted: Color(0xFF857A69),
    accent: Color(0xFF3F6B5C),
    onAccent: Color(0xFFF7F2EA),
  ),
];

RazedPalette paletteById(String id) => razedPalettes.firstWhere(
      (p) => p.id == id,
      orElse: () => razedPalettes.first,
    );

ThemeData buildTheme(RazedPalette p) {
  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.accent,
    onSecondary: p.onAccent,
    error: const Color(0xFFE5484D),
    onError: Colors.white,
    surface: p.surface,
    onSurface: p.text,
    surfaceContainerHighest: p.surfaceHigh,
    onSurfaceVariant: p.muted,
    outline: p.muted.withValues(alpha: 0.45),
    outlineVariant: p.muted.withValues(alpha: 0.18),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    canvasColor: p.background,
    dividerColor: p.muted.withValues(alpha: 0.16),
    iconTheme: IconThemeData(color: p.text),
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      modalBackgroundColor: p.surface,
      showDragHandle: true,
      dragHandleColor: p.muted.withValues(alpha: 0.4),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: p.muted,
      textColor: p.text,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.surfaceHigh,
      contentTextStyle: TextStyle(color: p.text),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: TextStyle(color: p.text, fontSize: 12),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
      selectionColor: p.accent.withValues(alpha: 0.3),
      selectionHandleColor: p.accent,
    ),
  );
}
