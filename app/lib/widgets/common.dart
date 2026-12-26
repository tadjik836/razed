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

/// Логотип Raze — чёрно-белая маска (чёрный фон, белое лицо).
class RazedMark extends StatelessWidget {
  const RazedMark({super.key, this.size = 48, required this.palette});

  final double size;
  final RazedPalette palette;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      ),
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
    final rect = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(26));
    canvas.drawRRect(rect, Paint()..color = bg);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0x38FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final fill = Paint()
      ..color = fg
      ..style = PaintingStyle.fill;

    final leftEye = Path()
      ..moveTo(18, 23)
      ..lineTo(25, 27)
      ..lineTo(27, 25)
      ..lineTo(33, 32)
      ..lineTo(36, 30)
      ..lineTo(41, 39)
      ..lineTo(45, 47)
      ..lineTo(38, 45)
      ..lineTo(35, 47)
      ..lineTo(29, 40)
      ..lineTo(26, 42)
      ..lineTo(22, 33)
      ..close();

    final rightEye = Path()
      ..moveTo(82, 23)
      ..lineTo(75, 27)
      ..lineTo(73, 25)
      ..lineTo(67, 32)
      ..lineTo(64, 30)
      ..lineTo(59, 39)
      ..lineTo(55, 47)
      ..lineTo(62, 45)
      ..lineTo(65, 47)
      ..lineTo(71, 40)
      ..lineTo(74, 42)
      ..lineTo(78, 33)
      ..close();

    final grin = Path()
      ..moveTo(12, 41)
      ..lineTo(19, 48)
      ..lineTo(22, 40)
      ..lineTo(26, 53)
      ..lineTo(31, 46)
      ..lineTo(34, 55)
      ..lineTo(40, 50)
      ..lineTo(43, 58)
      ..lineTo(48, 54)
      ..lineTo(50, 59)
      ..lineTo(52, 54)
      ..lineTo(57, 58)
      ..lineTo(60, 50)
      ..lineTo(66, 55)
      ..lineTo(69, 46)
      ..lineTo(74, 53)
      ..lineTo(78, 40)
      ..lineTo(81, 48)
      ..lineTo(88, 41)
      ..lineTo(82, 62)
      ..lineTo(76, 60)
      ..lineTo(73, 74)
      ..lineTo(67, 68)
      ..lineTo(61, 81)
      ..lineTo(55, 72)
      ..lineTo(50, 78)
      ..lineTo(45, 72)
      ..lineTo(39, 81)
      ..lineTo(33, 68)
      ..lineTo(27, 74)
      ..lineTo(24, 60)
      ..lineTo(18, 62)
      ..close();

    canvas.drawPath(leftEye, fill);
    canvas.drawPath(rightEye, fill);
    canvas.drawPath(grin, fill);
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
