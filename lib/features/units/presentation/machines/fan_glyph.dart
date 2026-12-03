import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'machine_motion.dart';

/// Icon-sized fan in one colour: three swept blades around a hub, inside a
/// thin ring. Spins while [on], with the same spin-up/coast-down as the big
/// fan. Use where an icon would go (Material has no plain fan icon).
class FanGlyph extends StatelessWidget {
  const FanGlyph({
    super.key,
    required this.on,
    required this.color,
    this.size = 16,
  });

  final bool on;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: size,
        child: MachineMotion(
          on: on,
          maxSpeed: 12,
          builder: (context, power, angle, time) => CustomPaint(
            painter: _FanGlyphPainter(angle: angle, color: color),
          ),
        ),
      ),
    );
  }
}

class _FanGlyphPainter extends CustomPainter {
  _FanGlyphPainter({required this.angle, required this.color});

  final double angle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);
    final fill = Paint()..color = color;

    canvas.drawCircle(
      c,
      r * 0.92,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, r * 0.12)
        ..color = color.withValues(alpha: 0.55),
    );

    final blade = Path()
      ..moveTo(0, -r * 0.14)
      ..cubicTo(r * 0.34, -r * 0.20, r * 0.50, -r * 0.58, r * 0.18, -r * 0.74)
      ..cubicTo(
        -r * 0.02,
        -r * 0.82,
        -r * 0.26,
        -r * 0.70,
        -r * 0.22,
        -r * 0.48,
      )
      ..cubicTo(-r * 0.18, -r * 0.30, -r * 0.08, -r * 0.18, 0, -r * 0.14)
      ..close();
    for (var i = 0; i < 3; i++) {
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(angle + i * 2 * math.pi / 3)
        ..drawPath(blade, fill)
        ..restore();
    }
    canvas.drawCircle(c, r * 0.20, fill);
  }

  @override
  bool shouldRepaint(_FanGlyphPainter old) =>
      old.angle != angle || old.color != color;
}
