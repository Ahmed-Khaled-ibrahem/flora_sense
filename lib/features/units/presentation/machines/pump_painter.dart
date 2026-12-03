import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import 'machine_motion.dart';

/// A centrifugal water pump on a base plate, seen from the side.
///
/// Water comes in from the tank on the left into the pump housing, and leaves
/// through the outlet pipe up and over to a nozzle. While running, water flows
/// along the pipes, the impeller turns behind the housing window, the pressure
/// gauge rises, the motor hums and a jet of water sprays out of the nozzle.
class PumpPainter extends CustomPainter {
  PumpPainter({
    required this.power,
    required this.angle,
    required this.time,
    required this.water,
    required this.motor,
    required this.metal,
    required this.led,
  });

  final double power;
  final double angle;
  final double time;
  final Color water;
  final Color motor;
  final MachineMetal metal;
  final Color led;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final w = size.width;
    final h = size.height;
    final R = math.min(w * 0.17, h * 0.19); // housing radius
    final pt = R * 0.46; // pipe thickness
    final hc = Offset(w * 0.30, h * 0.64); // housing centre
    final baseTop = hc.dy + R * 1.22;

    // pipe layout
    final outX = hc.dx - R * 0.45;
    final topY = h * 0.13 + pt / 2;
    final bend = pt * 1.4;
    final nozzleX = w * 0.68;
    final inlet = Path()
      ..moveTo(-pt, hc.dy)
      ..lineTo(hc.dx - R * 0.92, hc.dy);
    final outlet = Path()
      ..moveTo(outX, hc.dy - R * 0.78)
      ..lineTo(outX, topY + bend)
      ..quadraticBezierTo(outX, topY, outX + bend, topY)
      ..lineTo(nozzleX, topY);

    _basePlate(canvas, w, baseTop, R);
    _pipe(canvas, inlet, pt);
    _pipe(canvas, outlet, pt);
    _flow(canvas, inlet, pt);
    _flow(canvas, outlet, pt);
    _flange(canvas, Offset(hc.dx - R * 1.08, hc.dy), pt, vertical: true);
    _flange(canvas, Offset(outX, hc.dy - R * 1.02), pt, vertical: false);
    _nozzle(canvas, Offset(nozzleX, topY), pt);
    _gauge(canvas, Offset((outX + bend + nozzleX) / 2, topY), pt, R);

    // the motor hums while running
    final hum = math.sin(time * 75) * 0.8 * power;
    canvas
      ..save()
      ..translate(0, hum);
    _housing(canvas, hc, R, baseTop);
    _motor(canvas, hc, R, w, baseTop);
    canvas.restore();

    _jet(canvas, Offset(nozzleX + pt * 0.95, topY), pt, w, h);
  }

  void _basePlate(Canvas canvas, double w, double top, double R) {
    final plate = Rect.fromLTRB(w * 0.08, top, w * 0.95, top + R * 0.24);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(plate.center.dx, plate.bottom + 2),
        width: plate.width * 1.02,
        height: R * 0.22,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, const Radius.circular(4)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [metal.mid, metal.dark],
        ).createShader(plate),
    );
    for (final x in [plate.left + R * 0.25, plate.right - R * 0.25]) {
      canvas.drawCircle(
        Offset(x, plate.center.dy),
        R * 0.06,
        Paint()..color = metal.light,
      );
    }
  }

  void _pipe(Canvas canvas, Path path, double pt) {
    Paint stroke(double width, Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    canvas
      ..drawPath(path, stroke(pt, metal.dark))
      ..drawPath(path, stroke(pt * 0.80, metal.mid))
      // the water channel: dim when still, bright when flowing
      ..drawPath(
        path,
        stroke(
          pt * 0.50,
          Color.lerp(
            metal.shadow.withValues(alpha: 0.55),
            water,
            0.30 + 0.70 * power,
          )!,
        ),
      );
  }

  /// Moving bubbles of light along the channel show the water flowing.
  void _flow(Canvas canvas, Path path, double pt) {
    if (power < 0.03) return;
    final dash = pt * 0.65;
    final period = pt * 1.7;
    final offset = (angle * pt * 0.30) % period;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = pt * 0.20
      ..color = Colors.white.withValues(alpha: 0.65 * power);
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = offset - period; d < m.length; d += period) {
        final a = d.clamp(0.0, m.length);
        final b = (d + dash).clamp(0.0, m.length);
        if (b - a > 0.5) canvas.drawPath(m.extractPath(a, b), paint);
      }
    }
  }

  void _flange(Canvas canvas, Offset at, double pt, {required bool vertical}) {
    final r = vertical
        ? Rect.fromCenter(center: at, width: pt * 0.32, height: pt * 1.35)
        : Rect.fromCenter(center: at, width: pt * 1.35, height: pt * 0.32);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(2)),
      Paint()..color = metal.dark,
    );
  }

  void _nozzle(Canvas canvas, Offset at, double pt) {
    final len = pt * 0.95;
    final path = Path()
      ..moveTo(at.dx, at.dy - pt * 0.55)
      ..lineTo(at.dx + len, at.dy - pt * 0.28)
      ..lineTo(at.dx + len, at.dy + pt * 0.28)
      ..lineTo(at.dx, at.dy + pt * 0.55)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [metal.light, metal.mid, metal.dark],
        ).createShader(Rect.fromLTWH(at.dx, at.dy - pt * 0.55, len, pt * 1.1)),
    );
  }

  /// Pressure gauge hanging under the outlet pipe.
  void _gauge(Canvas canvas, Offset onPipe, double pt, double R) {
    final gr = R * 0.42;
    final g = Offset(onPipe.dx, onPipe.dy + pt / 2 + pt * 0.35 + gr);
    canvas.drawRect(
      Rect.fromLTRB(g.dx - pt * 0.14, onPipe.dy, g.dx + pt * 0.14, g.dy - gr),
      Paint()..color = metal.dark,
    );
    canvas.drawCircle(g, gr, Paint()..color = metal.dark);
    canvas.drawCircle(g, gr * 0.84, Paint()..color = const Color(0xFFF8FAFC));
    // dial: green band then red band
    const start = math.pi * 0.75;
    const sweep = math.pi * 1.5;
    final dial = Rect.fromCircle(center: g, radius: gr * 0.66);
    final band = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = gr * 0.12;
    canvas
      ..drawArc(
        dial,
        start,
        sweep * 0.7,
        false,
        band..color = const Color(0xFF22C55E),
      )
      ..drawArc(
        dial,
        start + sweep * 0.7,
        sweep * 0.3,
        false,
        band..color = const Color(0xFFEF4444),
      );
    final tick = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 1;
    for (var i = 0; i <= 6; i++) {
      final a = start + sweep * i / 6;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(g + d * (gr * 0.50), g + d * (gr * 0.60), tick);
    }
    // needle reads the running pressure, with a little flutter
    final reading = (0.62 * power + 0.02 * math.sin(time * 23) * power).clamp(
      0.0,
      1.0,
    );
    final na = start + sweep * reading;
    canvas.drawLine(
      g,
      g + Offset(math.cos(na), math.sin(na)) * (gr * 0.62),
      Paint()
        ..color = const Color(0xFFDC2626)
        ..strokeWidth = gr * 0.10
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(g, gr * 0.10, Paint()..color = const Color(0xFF334155));
  }

  void _housing(Canvas canvas, Offset hc, double R, double baseTop) {
    // foot
    canvas.drawRect(
      Rect.fromLTRB(
        hc.dx - R * 0.45,
        hc.dy + R * 0.6,
        hc.dx + R * 0.45,
        baseTop,
      ),
      Paint()..color = metal.dark,
    );
    // casing
    canvas.drawCircle(
      hc,
      R,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.45),
          colors: [metal.light, metal.mid, metal.dark],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: hc, radius: R)),
    );
    // bolts
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + math.pi / 8;
      canvas.drawCircle(
        hc + Offset(math.cos(a), math.sin(a)) * (R * 0.85),
        R * 0.05,
        Paint()..color = metal.shadow.withValues(alpha: 0.7),
      );
    }
    // window with the impeller
    final wr = R * 0.66;
    canvas.drawCircle(hc, wr, Paint()..color = const Color(0xFF0B1E2B));
    canvas.drawCircle(
      hc,
      wr,
      Paint()..color = water.withValues(alpha: 0.18 + 0.45 * power),
    );
    canvas
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: hc, radius: wr)));
    if (power > 0.1) {
      for (var k = 2; k >= 1; k--) {
        _impeller(
          canvas,
          hc,
          R,
          angle * 1.4 - k * 0.22 * power,
          0.25 * power / k,
        );
      }
    }
    _impeller(canvas, hc, R, angle * 1.4, 1 - 0.35 * power);
    canvas.restore();
    canvas.drawCircle(
      hc,
      wr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = R * 0.07
        ..color = metal.dark,
    );
    // glass glint
    canvas.drawArc(
      Rect.fromCircle(center: hc, radius: wr * 0.78),
      math.pi * 1.1,
      math.pi * 0.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = R * 0.06
        ..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  void _impeller(Canvas canvas, Offset hc, double R, double a, double alpha) {
    final vane = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = R * 0.09
      ..strokeCap = StrokeCap.round
      ..color = metal.light.withValues(alpha: alpha);
    final path = Path()
      ..moveTo(0, -R * 0.13)
      ..quadraticBezierTo(R * 0.30, -R * 0.28, R * 0.20, -R * 0.58);
    for (var i = 0; i < 6; i++) {
      canvas
        ..save()
        ..translate(hc.dx, hc.dy)
        ..rotate(a + i * math.pi / 3)
        ..drawPath(path, vane)
        ..restore();
    }
    canvas.drawCircle(
      hc,
      R * 0.15,
      Paint()..color = metal.mid.withValues(alpha: alpha),
    );
  }

  void _motor(Canvas canvas, Offset hc, double R, double w, double baseTop) {
    final left = hc.dx + R * 1.12;
    final right = w * 0.90;
    final top = hc.dy - R * 0.82;
    final bottom = hc.dy + R * 0.82;

    // feet
    final foot = Paint()..color = metal.dark;
    for (final x in [left + R * 0.35, right - R * 0.70]) {
      canvas.drawRect(
        Rect.fromLTRB(x, bottom - R * 0.1, x + R * 0.38, baseTop),
        foot,
      );
    }
    // shaft coupling to the housing
    canvas.drawRect(
      Rect.fromLTRB(
        hc.dx + R * 0.85,
        hc.dy - R * 0.30,
        left + 2,
        hc.dy + R * 0.30,
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [metal.light, metal.dark],
        ).createShader(Rect.fromLTRB(0, hc.dy - R * 0.3, 1, hc.dy + R * 0.3)),
    );
    // body
    final body = Rect.fromLTRB(left, top, right, bottom);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(R * 0.28)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(motor, Colors.white, 0.30)!,
            motor,
            Color.lerp(motor, Colors.black, 0.40)!,
          ],
          stops: const [0, 0.45, 1],
        ).createShader(body),
    );
    // cooling fins
    final fin = Paint()
      ..color = Color.lerp(motor, Colors.black, 0.45)!.withValues(alpha: 0.45)
      ..strokeWidth = R * 0.05
      ..strokeCap = StrokeCap.round;
    for (var x = left + R * 0.30; x < right - R * 0.55; x += R * 0.20) {
      canvas
        ..drawLine(Offset(x, top + R * 0.12), Offset(x, top + R * 0.42), fin)
        ..drawLine(
          Offset(x, bottom - R * 0.42),
          Offset(x, bottom - R * 0.12),
          fin,
        );
    }
    // end cap
    final cap = Rect.fromLTRB(
      right - R * 0.34,
      top + R * 0.06,
      right,
      bottom - R * 0.06,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(cap, Radius.circular(R * 0.22)),
      Paint()..color = Color.lerp(motor, Colors.black, 0.25)!,
    );
    // name plate with the power light
    final plate = Rect.fromCenter(
      center: Offset((left + right - R * 0.34) / 2, hc.dy),
      width: R * 1.0,
      height: R * 0.62,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, Radius.circular(R * 0.08)),
      Paint()..color = Colors.white.withValues(alpha: 0.88),
    );
    final line = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.2;
    for (var i = 0; i < 3; i++) {
      final y = plate.top + plate.height * (0.28 + i * 0.22);
      canvas.drawLine(
        Offset(plate.left + R * 0.12, y),
        Offset(plate.right - R * (i == 0 ? 0.34 : 0.12), y),
        line,
      );
    }
    final ledAt = Offset(
      plate.right - R * 0.16,
      plate.top + plate.height * 0.28,
    );
    if (power > 0.02) {
      canvas.drawCircle(
        ledAt,
        R * 0.14,
        Paint()
          ..color = led.withValues(alpha: 0.6 * power)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawCircle(
      ledAt,
      R * 0.065,
      Paint()..color = power > 0.02 ? led : const Color(0xFF94A3B8),
    );
  }

  /// The water jet leaving the nozzle, with droplets breaking off it.
  void _jet(Canvas canvas, Offset n, double pt, double w, double h) {
    if (power < 0.02) return;
    final reach = w * 0.32 * (0.30 + 0.70 * power);
    final fall = h * 0.58;
    Offset at(double u) => n + Offset(u * reach, u * u * fall);

    final stream = Path()..moveTo(n.dx, n.dy);
    for (var i = 1; i <= 16; i++) {
      final p = at(i / 16);
      stream.lineTo(p.dx, p.dy);
    }
    canvas
      ..drawPath(
        stream,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = pt * 0.40 * (0.5 + 0.5 * power)
          ..color = water.withValues(alpha: 0.55 * power),
      )
      ..drawPath(
        stream,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: 0.45 * power),
      );

    const drops = 16;
    final drop = Paint();
    for (var i = 0; i < drops; i++) {
      final u = frac(time * 1.5 + i / drops);
      final spread = math.sin(i * 12.9898) * pt * 0.55 * u;
      final p = at(u) + Offset(spread * 0.3, spread);
      drop.color = Color.lerp(
        water,
        Colors.white,
        0.25,
      )!.withValues(alpha: power * (1 - 0.6 * u));
      canvas.drawCircle(p, pt * 0.13 * (1 - 0.3 * u) + 0.6, drop);
    }
  }

  @override
  bool shouldRepaint(PumpPainter old) =>
      old.power != power ||
      old.angle != angle ||
      old.time != time ||
      old.water != water ||
      old.motor != motor ||
      old.metal != metal;
}
