import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'machine_motion.dart';

/// A pedestal fan seen from the front: base, pole, motor, three swept blades
/// and a wire guard. While running, the blades blur and air streams out.
class FanPainter extends CustomPainter {
  FanPainter({
    required this.power,
    required this.angle,
    required this.time,
    required this.blade,
    required this.metal,
    required this.led,
  });

  final double power;
  final double angle;
  final double time;
  final Color blade;
  final MachineMetal metal;
  final Color led;

  static const _bladeCount = 3;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final w = size.width;
    final h = size.height;
    final r = math.min(w * 0.40, h * 0.36);
    final c = Offset(w / 2, h * 0.06 + r);
    final baseY = h * 0.94;

    _stand(canvas, c, r, baseY);

    // back of the guard
    canvas.drawCircle(
      c,
      r,
      Paint()..color = metal.shadow.withValues(alpha: 0.10),
    );

    // motor housing, seen through the blades
    canvas.drawCircle(
      c,
      r * 0.30,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          colors: [metal.light, metal.dark],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.30)),
    );

    // spinning blur disc
    if (power > 0.05) {
      canvas.drawCircle(
        c,
        r * 0.92,
        Paint()
          ..shader = RadialGradient(
            colors: [
              blade.withValues(alpha: 0.04),
              blade.withValues(alpha: 0.30 * power),
              blade.withValues(alpha: 0),
            ],
            stops: const [0.25, 0.78, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r * 0.92)),
      );
    }

    // trailing ghosts give motion blur at speed
    if (power > 0.1) {
      for (var k = 3; k >= 1; k--) {
        _blades(
          canvas,
          c,
          r,
          angle - k * 0.17 * power,
          0.20 * power / k,
          ghost: true,
        );
      }
    }
    _blades(canvas, c, r, angle, 1 - 0.45 * power);

    _guard(canvas, c, r);
    _cap(canvas, c, r);
    _wind(canvas, c, r);
  }

  Path _bladePath(double r) => Path()
    ..moveTo(0, -r * 0.20)
    ..cubicTo(r * 0.36, -r * 0.26, r * 0.58, -r * 0.70, r * 0.24, -r * 0.88)
    ..cubicTo(r * 0.04, -r * 0.97, -r * 0.30, -r * 0.88, -r * 0.27, -r * 0.62)
    ..cubicTo(-r * 0.24, -r * 0.42, -r * 0.12, -r * 0.24, 0, -r * 0.20)
    ..close();

  void _blades(
    Canvas canvas,
    Offset c,
    double r,
    double a,
    double alpha, {
    bool ghost = false,
  }) {
    final path = _bladePath(r);
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Color.lerp(blade, Colors.black, 0.30)!.withValues(alpha: alpha),
          blade.withValues(alpha: alpha),
          Color.lerp(blade, Colors.white, 0.40)!.withValues(alpha: alpha),
        ],
      ).createShader(Rect.fromLTRB(-r, -r, r, 0));
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Color.lerp(
        blade,
        Colors.black,
        0.45,
      )!.withValues(alpha: alpha * 0.8);

    for (var i = 0; i < _bladeCount; i++) {
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(a + i * 2 * math.pi / _bladeCount)
        ..drawPath(path, fill);
      if (!ghost) canvas.drawPath(path, edge);
      canvas.restore();
    }
  }

  void _guard(Canvas canvas, Offset c, double r) {
    final wire = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = metal.dark.withValues(alpha: 0.65);
    for (final k in const [0.42, 0.62, 0.82]) {
      canvas.drawCircle(c, r * k, wire);
    }
    const spokes = 28;
    for (var i = 0; i < spokes; i++) {
      final a = i * 2 * math.pi / spokes;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r * 0.24), c + d * r, wire);
    }
    // rim with a highlight on the upper left
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..color = metal.mid,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      math.pi * 1.05,
      math.pi * 0.55,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.02
        ..strokeCap = StrokeCap.round
        ..color = metal.light,
    );
  }

  void _cap(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(
      c,
      r * 0.15,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: [metal.light, metal.mid, metal.dark],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.15)),
    );
    final lit = power > 0.02;
    if (lit) {
      canvas.drawCircle(
        c,
        r * 0.10,
        Paint()
          ..color = blade.withValues(alpha: 0.5 * power)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawCircle(
      c,
      r * 0.055,
      Paint()..color = lit ? Color.lerp(metal.dark, blade, power)! : metal.dark,
    );
  }

  void _stand(Canvas canvas, Offset c, double r, double baseY) {
    final cx = c.dx;
    // floor shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, baseY),
        width: r * 1.6,
        height: r * 0.16,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    // pole
    final pole = Rect.fromLTRB(
      cx - r * 0.06,
      c.dy,
      cx + r * 0.06,
      baseY - r * 0.12,
    );
    canvas.drawRect(
      pole,
      Paint()
        ..shader = LinearGradient(
          colors: [metal.dark, metal.light, metal.mid, metal.dark],
          stops: const [0, 0.35, 0.65, 1],
        ).createShader(pole),
    );
    // collar
    final collar = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, (c.dy + r + baseY - r * 0.24) / 2),
        width: r * 0.20,
        height: r * 0.10,
      ),
      Radius.circular(r * 0.03),
    );
    canvas.drawRRect(collar, Paint()..color = metal.dark);
    // base
    final base = Rect.fromCenter(
      center: Offset(cx, baseY - r * 0.10),
      width: r * 1.36,
      height: r * 0.28,
    );
    canvas.drawOval(
      base,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [metal.light, metal.mid, metal.dark],
        ).createShader(base),
    );
    // power light on the base
    final ledAt = Offset(cx + r * 0.40, baseY - r * 0.10);
    if (power > 0.02) {
      canvas.drawCircle(
        ledAt,
        r * 0.09,
        Paint()
          ..color = led.withValues(alpha: 0.6 * power)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawCircle(
      ledAt,
      r * 0.04,
      Paint()..color = power > 0.02 ? led : metal.shadow.withValues(alpha: 0.6),
    );
  }

  /// Air streaks pushing out from the blades toward the viewer.
  void _wind(Canvas canvas, Offset c, double r) {
    if (power < 0.05) return;
    const streaks = 10;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2;
    for (var i = 0; i < streaks; i++) {
      final u = frac(time * 0.75 + i / streaks);
      final a = i * 2 * math.pi / streaks + 0.4 * math.sin(i * 1.7);
      final d = Offset(math.cos(a), math.sin(a));
      final n = Offset(-d.dy, d.dx);
      final start = c + d * (r * (0.50 + 0.75 * u));
      final end = start + d * (r * 0.30);
      final ctrl = (start + end) / 2 + n * (r * 0.08);
      paint.color = Color.lerp(
        blade,
        Colors.white,
        0.35,
      )!.withValues(alpha: 0.60 * power * math.sin(u * math.pi));
      canvas.drawPath(
        Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(FanPainter old) =>
      old.power != power ||
      old.angle != angle ||
      old.time != time ||
      old.blade != blade ||
      old.metal != metal;
}
