import 'package:flutter/material.dart';

import '../app_state.dart';
import '../themes.dart';
import '../url_utils.dart';

/// Круглая кнопка панели инструментов.
class ToolButton extends StatelessWidget {
  const ToolButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    return IconButton(
      icon: Icon(icon, size: 21),
      tooltip: tooltip,
      onPressed: onPressed,
      color: color ?? p.text,
      disabledColor: p.muted.withValues(alpha: 0.4),
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

/// Кнопка со счётчиком открытых вкладок (мобильная версия).
class TabCounterButton extends StatelessWidget {
  const TabCounterButton({super.key, required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    return IconButton(
      tooltip: 'Вкладки',
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      icon: Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: p.text, width: 1.8),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          count > 99 ? '∞' : '$count',
          style: TextStyle(color: p.text, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// Логотип Razed — строчная «r» с точкой. Рисуется кодом, без картинок.
class RazedMark extends StatelessWidget {
  const RazedMark({super.key, this.size = 48, required this.palette});

  final double size;
  final RazedPalette palette;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MarkPainter(palette.accent, palette.onAccent),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.bg, this.fg);

  final Color bg;
  final Color fg;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(28)),
      Paint()..color = bg,
    );
    final stroke = Paint()
      ..color = fg
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(34, 73)
      ..lineTo(34, 50)
      ..arcToPoint(const Offset(54, 30), radius: const Radius.circular(20))
      ..lineTo(62, 30);
    canvas.drawPath(path, stroke);
    canvas.drawCircle(const Offset(70, 73), 8, Paint()..color = fg);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.bg != bg || old.fg != fg;
}

/// Квадратик с первой буквой сайта — замена фавиконке.
class SiteBadge extends StatelessWidget {
  const SiteBadge({super.key, required this.url, this.size = 18, this.home = false});

  final String? url;
  final double size;
  final bool home;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    if (home || url == null) {
      return RazedMark(size: size, palette: p);
    }
    final host = displayHost(url!);
    final letter = host.isEmpty ? '•' : host.characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: p.accent,
          fontSize: size * 0.55,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}
