import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Tank diagram with moving waves and rising bubbles.
/// Turns red and shows the alarm line when the level is at or below [alarm].
class WaterTank extends StatefulWidget {
  const WaterTank({super.key, required this.level, required this.alarm});

  /// 0..100
  final int level;

  /// Low-tank alarm threshold, 0..100.
  final int alarm;

  @override
  State<WaterTank> createState() => _WaterTankState();
}

class _WaterTankState extends State<WaterTank>
    with SingleTickerProviderStateMixin {
  late final _wave = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    final low = widget.level <= widget.alarm;
    final color = low ? p.coral : p.water;

    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: widget.level / 100),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
        builder: (context, level, _) => AnimatedBuilder(
          animation: _wave,
          builder: (context, _) => CustomPaint(
            painter: _TankPainter(
              level: level,
              alarm: widget.alarm / 100,
              phase: _wave.value * 2 * math.pi,
              color: color,
              glass: p.cardBorder,
              text: p.text,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(level * 100).round()}%',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: p.text,
                      shadows: [Shadow(color: p.bg, blurRadius: 8)],
                    ),
                  ),
                  if (low)
                    Icon(Icons.warning_amber_rounded, color: p.coral, size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TankPainter extends CustomPainter {
  _TankPainter({
    required this.level,
    required this.alarm,
    required this.phase,
    required this.color,
    required this.glass,
    required this.text,
  });

  final double level;
  final double alarm;
  final double phase;
  final Color color;
  final Color glass;
  final Color text;

  @override
  void paint(Canvas canvas, Size size) {
    const capH = 10.0;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, capH, size.width - 8, size.height - capH - 2),
      const Radius.circular(18),
    );

    // cap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width / 2, capH / 2 + 1),
          width: size.width * 0.4,
          height: capH,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = glass,
    );

    // glass background
    canvas.drawRRect(body, Paint()..color = color.withValues(alpha: 0.07));

    canvas.save();
    canvas.clipRRect(body);
    final r = body.outerRect;
    final surface = r.bottom - r.height * level;
    final amp = level <= 0.01 || level >= 0.99 ? 0.0 : 4.0;

    Path wave(double shift, double a) {
      final path = Path()..moveTo(r.left, r.bottom);
      for (double x = r.left; x <= r.right; x += 4) {
        final y =
            surface + math.sin((x / r.width) * 2 * math.pi + phase + shift) * a;
        path.lineTo(x, y);
      }
      path
        ..lineTo(r.right, r.bottom)
        ..close();
      return path;
    }

    canvas.drawPath(
      wave(math.pi, amp * 0.8),
      Paint()..color = color.withValues(alpha: 0.35),
    );
    canvas.drawPath(
      wave(0, amp),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.75), color],
        ).createShader(Rect.fromLTRB(r.left, surface, r.right, r.bottom)),
    );

    // bubbles
    final bubble = Paint()..color = Colors.white.withValues(alpha: 0.5);
    for (var i = 0; i < 5; i++) {
      final t = ((phase / (2 * math.pi)) + i / 5) % 1.0;
      final y = r.bottom - t * (r.bottom - surface);
      if (y < surface + 4) continue;
      final x =
          r.left + r.width * (0.2 + 0.15 * i) + math.sin(phase * 2 + i) * 3;
      canvas.drawCircle(Offset(x, y), 1.6 + (i % 3), bubble);
    }

    // alarm line
    final ay = r.bottom - r.height * alarm;
    final dash = Paint()
      ..color = const Color(0xFFEF4F5A).withValues(alpha: 0.8)
      ..strokeWidth = 1.5;
    for (double x = r.left + 4; x < r.right - 4; x += 8) {
      canvas.drawLine(Offset(x, ay), Offset(x + 4, ay), dash);
    }
    canvas.restore();

    // scale ticks
    final tick = Paint()
      ..color = text.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final y = r.bottom - r.height * i / 4;
      canvas.drawLine(Offset(r.left, y), Offset(r.left + 8, y), tick);
    }

    // outline + shine
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: 0.6),
    );
    canvas.drawLine(
      Offset(r.right - 10, r.top + 16),
      Offset(r.right - 10, r.top + r.height * 0.45),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_TankPainter old) => true;
}
