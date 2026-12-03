import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Round gauge whose arc and number animate to new values.
class RadialGauge extends StatelessWidget {
  const RadialGauge({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.label,
    required this.color,
    this.icon,
  });

  /// Null shows "--" (sensor not ready).
  final double? value;
  final double min;
  final double max;
  final String unit;
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    final target = value == null
        ? 0.0
        : ((value! - min) / (max - min)).clamp(0.0, 1.0);

    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: target),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, fraction, _) => CustomPaint(
              painter: _GaugePainter(fraction, color, p.cardBorder),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) Icon(icon, size: 16, color: color),
                    FittedBox(
                      child: Text(
                        value == null
                            ? '--'
                            : '${(min + fraction * (max - min)).toStringAsFixed(unit == '%' ? 0 : 1)}$unit',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: p.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: p.muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.fraction, this.color, this.track);

  final double fraction;
  final Color color;
  final Color track;

  static const _start = math.pi * 0.75;
  static const _sweep = math.pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.09;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - stroke,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;

    canvas.drawArc(rect, _start, _sweep, false, base..color = track);
    if (fraction <= 0) return;

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke
      ..shader = SweepGradient(
        endAngle: _sweep,
        colors: [color.withValues(alpha: 0.45), color],
        transform: const GradientRotation(_start),
      ).createShader(rect);
    canvas.drawArc(rect, _start, _sweep * fraction, false, arc);

    // glowing tip
    final angle = _start + _sweep * fraction;
    final tip =
        rect.center +
        Offset(math.cos(angle), math.sin(angle)) * (rect.width / 2);
    canvas.drawCircle(
      tip,
      stroke * 0.9,
      Paint()..color = color.withValues(alpha: 0.25),
    );
    canvas.drawCircle(tip, stroke * 0.42, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}
