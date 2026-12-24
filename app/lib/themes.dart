import 'dart:convert';

import 'package:flutter/material.dart';

/// Палитра одной темы Raze. Все экраны берут цвета только отсюда,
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
    this.builtin = false,
    this.source = 'builtin',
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
  final bool builtin;
  final String source;

  bool get isDark => brightness == Brightness.dark;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dark': isDark,
        'bg': colorToHex(background),
        'surface': colorToHex(surface),
        'high': colorToHex(surfaceHigh),
        'text': colorToHex(text),
        'muted': colorToHex(muted),
        'accent': colorToHex(accent),
        'on': colorToHex(onAccent),
        'source': source,
      };

  factory RazedPalette.fromJson(Map<String, dynamic> json, {bool builtin = false}) {
    final bg = _parseColor(json['bg'], const Color(0xFF111113));
    final isDark = (json['dark'] as bool?) ?? (bg.computeLuminance() < 0.5);
    final accent = _parseColor(json['accent'], const Color(0xFFF0653F));
    return RazedPalette(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? json['id'] as String
          : 'custom-${DateTime.now().millisecondsSinceEpoch}',
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? json['name'] as String
          : 'Своя тема',
      brightness: isDark ? Brightness.dark : Brightness.light,
      background: bg,
      surface: _parseColor(json['surface'], const Color(0xFF19191C)),
      surfaceHigh: _parseColor(json['high'], const Color(0xFF25252A)),
      text: _parseColor(json['text'], isDark ? const Color(0xFFEDEBE7) : const Color(0xFF1D1B18)),
      muted: _parseColor(json['muted'], isDark ? const Color(0xFF8D8A85) : const Color(0xFF7A746A)),
      accent: accent,
      onAccent: _parseColor(json['on'], contrastOn(accent)),
      builtin: builtin,
      source: (json['source'] as String?) ?? (builtin ? 'builtin' : 'custom'),
    );
  }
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
    builtin: true,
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
    builtin: true,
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
    builtin: true,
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
    builtin: true,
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
    builtin: true,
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
    builtin: true,
  ),
];

String colorToHex(Color c) {
  final v = c.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

Color contrastOn(Color c) =>
    c.computeLuminance() > 0.56 ? const Color(0xFF141210) : const Color(0xFFF7F5F2);

Color _parseColor(dynamic raw, Color fallback) {
  if (raw is List && raw.length >= 3) {
    int byte(dynamic n) => ((n as num?)?.round() ?? 0).clamp(0, 255);
    return Color.fromARGB(255, byte(raw[0]), byte(raw[1]), byte(raw[2]));
  }
  if (raw is String) {
    final s = raw.trim().replaceFirst('#', '');
    if (s.length == 6) {
      final parsed = int.tryParse(s, radix: 16);
      if (parsed != null) return Color(0xFF000000 | parsed);
    }
  }
  return fallback;
}

Color _shiftColor(Color c, int delta) {
  int ch(double v) => ((v * 255).round() + delta).clamp(0, 255);
  return Color.fromARGB(255, ch(c.r), ch(c.g), ch(c.b));
}

/// Разбирает manifest.json темы из Магазина Chrome (блок theme.colors) в палитру Raze.
RazedPalette parseChromeThemeJson(String rawText) {
  final decoded = jsonDecode(rawText);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Ожидался JSON-объект manifest.json темы Chrome.');
  }
  final theme = decoded['theme'];
  final colors = (theme is Map && theme['colors'] is Map)
      ? Map<String, dynamic>.from(theme['colors'] as Map)
      : (decoded['colors'] is Map ? Map<String, dynamic>.from(decoded['colors'] as Map) : decoded);

  final bg = _parseColor(colors['ntp_background'] ?? colors['frame'] ?? colors['toolbar'], const Color(0xFF111113));
  final isDark = bg.computeLuminance() < 0.5;
  final surface = _parseColor(colors['toolbar'] ?? colors['frame'], _shiftColor(bg, isDark ? 12 : -10));
  final high = _parseColor(colors['omnibox_background'] ?? colors['button_background'], _shiftColor(surface, isDark ? 18 : -16));
  final text = _parseColor(
    colors['ntp_text'] ?? colors['tab_text'] ?? colors['bookmark_text'] ?? colors['omnibox_text'],
    isDark ? const Color(0xFFF0EEEA) : const Color(0xFF1B1917),
  );
  final muted = _parseColor(colors['tab_background_text'], _shiftColor(text, isDark ? -88 : 88));
  final accent = _parseColor(
    colors['toolbar_button_icon'] ?? colors['frame_incognito'] ?? colors['ntp_link'] ?? colors['frame'],
    const Color(0xFFF0653F),
  );
  final rawName = (decoded['name'] as String?) ?? 'Тема Chrome';
  final cleanName = rawName.startsWith('__MSG_') ? 'Тема Chrome' : rawName;

  return RazedPalette(
    id: 'chrome-${DateTime.now().millisecondsSinceEpoch}',
    name: cleanName.trim().isEmpty ? 'Тема Chrome' : cleanName.trim(),
    brightness: isDark ? Brightness.dark : Brightness.light,
    background: bg,
    surface: surface,
    surfaceHigh: high,
    text: text,
    muted: muted,
    accent: accent,
    onAccent: contrastOn(accent),
    builtin: false,
    source: 'chrome',
  );
}

RazedPalette paletteById(String id, [List<RazedPalette> all = razedPalettes]) =>
    all.firstWhere((p) => p.id == id, orElse: () => all.first);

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
