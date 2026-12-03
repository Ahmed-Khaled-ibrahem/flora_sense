import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Animated logo: a swaying leaf inside a breathing glow, with orbiting
/// water drops.
class FloraLogo extends StatefulWidget {
  const FloraLogo({super.key, this.size = 160});

  final double size;

  @override
  State<FloraLogo> createState() => _FloraLogoState();
}

class _FloraLogoState extends State<FloraLogo>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            CustomPaint(painter: _LogoPainter(_c.value, p)),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.t, this.p);

  final double t;
  final FloraPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final a = t * 2 * math.pi;
    final breathe = 0.5 + 0.5 * math.sin(a * 2);

    // glow
    canvas.drawCircle(
      c,
      r * (0.78 + 0.06 * breathe),
      Paint()
        ..shader = RadialGradient(
          colors: [p.mint.withValues(alpha: 0.45), p.mint.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // dashed orbit ring
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = p.leaf.withValues(alpha: 0.35);
    const dashes = 36;
    for (var i = 0; i < dashes; i += 2) {
      final start = (i / dashes) * 2 * math.pi + a * 0.5;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.82),
        start,
        (2 * math.pi / dashes) * 0.9,
        false,
        ring,
      );
    }

    // orbiting drops
    for (var i = 0; i < 3; i++) {
      final angle = a + i * 2 * math.pi / 3;
      final pos = c + Offset(math.cos(angle), math.sin(angle)) * r * 0.82;
      _drop(
        canvas,
        pos,
        r * 0.07,
        i == 0 ? p.water : (i == 1 ? p.mint : p.sun),
      );
    }

    // inner disc
    canvas.drawCircle(
      c,
      r * 0.56,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.leaf, p.mint],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.56)),
    );

    // swaying leaf
    canvas.save();
    canvas.translate(c.dx, c.dy + r * 0.18);
    canvas.rotate(0.12 * math.sin(a * 2));
    final leaf = Path()
      ..moveTo(0, 0)
      ..cubicTo(-r * 0.32, -r * 0.12, -r * 0.26, -r * 0.52, 0, -r * 0.62)
      ..cubicTo(r * 0.26, -r * 0.52, r * 0.32, -r * 0.12, 0, 0)
      ..close();
    canvas.drawPath(
      leaf,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
    canvas.drawLine(
      Offset.zero,
      Offset(0, -r * 0.5),
      Paint()
        ..color = p.leaf
        ..strokeWidth = r * 0.03
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset.zero,
      Offset(0, r * 0.14),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.95)
        ..strokeWidth = r * 0.04
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _drop(Canvas canvas, Offset c, double s, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - s * 1.4)
      ..quadraticBezierTo(c.dx + s * 1.1, c.dy, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx - s * 1.1, c.dy, c.dx, c.dy - s * 1.4)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.t != t || old.p != p;
}
