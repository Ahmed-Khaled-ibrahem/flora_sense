import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// A potted plant drawn live from the unit's data:
/// - soil moisture: green and upright when wet, yellow and drooping when dry
/// - pump on: water drops fall into the pot
/// - fan on: wind lines and stronger sway
/// - offline: grey and still
class LivePlant extends StatefulWidget {
  const LivePlant({
    super.key,
    required this.soil,
    required this.alive,
    required this.pumpOn,
    required this.fanOn,
  });

  /// 0..100
  final int soil;
  final bool alive;
  final bool pumpOn;
  final bool fanOn;

  @override
  State<LivePlant> createState() => _LivePlantState();
}

class _LivePlantState extends State<LivePlant>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void initState() {
    super.initState();
    if (widget.alive) _c.repeat();
  }

  @override
  void didUpdateWidget(LivePlant old) {
    super.didUpdateWidget(old);
    if (widget.alive && !_c.isAnimating) _c.repeat();
    if (!widget.alive && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.5, end: widget.soil / 100),
        duration: const Duration(milliseconds: 1500),
        curve: Curves.easeInOut,
        builder: (context, health, _) => AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _PlantPainter(
              t: _c.value,
              health: health,
              alive: widget.alive,
              pumpOn: widget.pumpOn && widget.alive,
              fanOn: widget.fanOn && widget.alive,
              p: p,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlantPainter extends CustomPainter {
  _PlantPainter({
    required this.t,
    required this.health,
    required this.alive,
    required this.pumpOn,
    required this.fanOn,
    required this.p,
  });

  final double t;

  /// 0 = bone dry, 1 = soaked
  final double health;
  final bool alive;
  final bool pumpOn;
  final bool fanOn;
  final FloraPalette p;

  static const _dryLeaf = Color(0xFFC9A227);
  static const _grey = Color(0xFF9AA5A0);

  Color _c(Color c) => alive ? c : Color.lerp(c, _grey, 0.75)!;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final a = t * 2 * math.pi;
    final vigor = health.clamp(0.0, 1.0);

    // ground glow
    canvas.drawCircle(
      Offset(cx, h * 0.55),
      h * 0.46,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                _c(p.mint).withValues(alpha: 0.28 * (0.4 + vigor)),
                _c(p.mint).withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(center: Offset(cx, h * 0.55), radius: h * 0.46),
            ),
    );

    // pot geometry
    final potTop = h * 0.66;
    final potBottom = h * 0.97;
    final potHalfTop = math.min(w, h) * 0.24;
    final potHalfBottom = potHalfTop * 0.72;

    // stem
    final sway = (fanOn ? 0.12 : 0.04) * math.sin(a * (fanOn ? 3 : 1));
    final droop = (1 - vigor) * 0.9; // 0 upright .. 0.9 drooping
    final stemH = h * (0.36 + 0.14 * vigor);
    final base = Offset(cx, potTop + 4);
    final tip = Offset(
      cx + stemH * (sway + droop * 0.35),
      potTop - stemH * (1 - droop * 0.25),
    );
    final ctrl = Offset(cx + stemH * sway * 0.4, potTop - stemH * 0.55);
    final leafColor = _c(Color.lerp(_dryLeaf, p.leaf, vigor)!);
    final stem = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
    canvas.drawPath(
      stem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(3, w * 0.022)
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(leafColor, Colors.black, 0.15)!,
    );

    // leaves along the stem, alternating sides
    const count = 5;
    for (var i = 0; i < count; i++) {
      final f = 0.3 + 0.7 * (i / (count - 1));
      final pos = _bezier(base, ctrl, tip, f);
      final side = i.isEven ? -1.0 : 1.0;
      final flutter = 0.08 * math.sin(a * (fanOn ? 4 : 1.5) + i);
      final angle = side * (0.9 + droop * 0.9) + flutter + sway;
      final len = h * (0.16 - 0.03 * f) * (0.75 + 0.25 * vigor);
      _leaf(canvas, pos, angle - math.pi / 2, len, leafColor, i);
    }

    // bud / flower when healthy
    if (vigor > 0.4) {
      final bloom = ((vigor - 0.4) / 0.6).clamp(0.0, 1.0);
      final r = h * 0.035 * (0.6 + 0.4 * bloom) * (1 + 0.06 * math.sin(a * 2));
      for (var k = 0; k < 5; k++) {
        final ang = k * 2 * math.pi / 5 + a * 0.2;
        canvas.drawCircle(
          tip + Offset(math.cos(ang), math.sin(ang)) * r,
          r * 0.85,
          Paint()..color = _c(const Color(0xFFFF8FAB)).withValues(alpha: bloom),
        );
      }
      canvas.drawCircle(tip, r * 0.7, Paint()..color = _c(p.sun));
    }

    // pot
    final pot = Path()
      ..moveTo(cx - potHalfTop, potTop)
      ..lineTo(cx + potHalfTop, potTop)
      ..lineTo(cx + potHalfBottom, potBottom)
      ..quadraticBezierTo(cx, potBottom + 6, cx - potHalfBottom, potBottom)
      ..close();
    final potRect = Rect.fromLTRB(
      cx - potHalfTop,
      potTop,
      cx + potHalfTop,
      potBottom,
    );
    canvas.drawPath(
      pot,
      Paint()
        ..shader = LinearGradient(
          colors: [_c(const Color(0xFFE07A4F)), _c(const Color(0xFFB4532A))],
        ).createShader(potRect),
    );
    // soil (darker when wet)
    final soilColor = _c(
      Color.lerp(const Color(0xFFA47551), const Color(0xFF4A2C1A), vigor)!,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, potTop + 2),
        width: potHalfTop * 1.9,
        height: h * 0.05,
      ),
      Paint()..color = soilColor,
    );
    // rim
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          cx - potHalfTop * 1.08,
          potTop - 2,
          cx + potHalfTop * 1.08,
          potTop + h * 0.06,
        ),
        const Radius.circular(6),
      ),
      Paint()..color = _c(const Color(0xFFCC6A40)),
    );
    // pot shine
    canvas.drawLine(
      Offset(cx - potHalfTop * 0.6, potTop + h * 0.09),
      Offset(cx - potHalfBottom * 0.6, potBottom - h * 0.05),
      Paint()
        ..color = Colors.white.withValues(alpha: alive ? 0.25 : 0.1)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    if (pumpOn) _drops(canvas, cx, potTop, h, a);
    if (fanOn) _wind(canvas, w, h, t);
  }

  Offset _bezier(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1 - t;
    return p0 * (u * u) + p1 * (2 * u * t) + p2 * (t * t);
  }

  void _leaf(
    Canvas canvas,
    Offset at,
    double angle,
    double len,
    Color color,
    int i,
  ) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(angle);
    final leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(len * 0.5, -len * 0.32, len, 0)
      ..quadraticBezierTo(len * 0.5, len * 0.32, 0, 0)
      ..close();
    canvas.drawPath(
      leaf,
      Paint()
        ..shader = LinearGradient(
          colors: [color, Color.lerp(color, Colors.white, 0.25)!],
        ).createShader(Rect.fromLTWH(0, -len * 0.3, len, len * 0.6)),
    );
    canvas.drawLine(
      Offset.zero,
      Offset(len * 0.85, 0),
      Paint()
        ..color = Color.lerp(color, Colors.black, 0.25)!
        ..strokeWidth = 1.2,
    );
    canvas.restore();
  }

  void _drops(Canvas canvas, double cx, double potTop, double h, double a) {
    final paint = Paint()..color = p.water;
    for (var i = 0; i < 4; i++) {
      final phase = ((a / (2 * math.pi)) * 2 + i / 4) % 1.0;
      final x = cx + (i - 1.5) * h * 0.06;
      final y = potTop - h * 0.32 + phase * h * 0.3;
      final s = h * 0.018;
      final path = Path()
        ..moveTo(x, y - s * 1.6)
        ..quadraticBezierTo(x + s, y, x, y + s)
        ..quadraticBezierTo(x - s, y, x, y - s * 1.6)
        ..close();
      canvas.drawPath(
        path,
        paint..color = p.water.withValues(alpha: 1 - phase * 0.6),
      );
    }
  }

  void _wind(Canvas canvas, double w, double h, double t) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final phase = (t * 2 + i / 3) % 1.0;
      final y = h * (0.2 + 0.15 * i);
      final x = w * (-0.2 + 1.2 * phase);
      paint.color = p.mint.withValues(alpha: math.sin(phase * math.pi) * 0.8);
      final path = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + w * 0.1, y - 6, x + w * 0.2, y)
        ..quadraticBezierTo(x + w * 0.26, y + 5, x + w * 0.22, y + 9);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_PlantPainter old) => true;
}
