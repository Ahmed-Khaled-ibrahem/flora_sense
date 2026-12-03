import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Soft colour blobs drifting slowly behind the whole page.
class AnimatedBackdrop extends StatefulWidget {
  const AnimatedBackdrop({super.key});

  @override
  State<AnimatedBackdrop> createState() => _AnimatedBackdropState();
}

class _AnimatedBackdropState extends State<AnimatedBackdrop>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _BlobPainter(_c.value, p),
        ),
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  _BlobPainter(this.t, this.p);

  final double t;
  final FloraPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = p.bg);
    final a = t * 2 * math.pi;
    final r = size.shortestSide;
    _blob(
      canvas,
      Offset(
        size.width * (0.18 + 0.08 * math.sin(a)),
        size.height * (0.22 + 0.06 * math.cos(a)),
      ),
      r * 0.55,
      p.blobA,
    );
    _blob(
      canvas,
      Offset(
        size.width * (0.85 + 0.06 * math.cos(a * 2)),
        size.height * (0.30 + 0.10 * math.sin(a)),
      ),
      r * 0.5,
      p.blobB,
    );
    _blob(
      canvas,
      Offset(
        size.width * (0.55 + 0.10 * math.sin(a + 1)),
        size.height * (0.92 + 0.05 * math.cos(a * 2)),
      ),
      r * 0.6,
      p.blobC,
    );
  }

  void _blob(Canvas canvas, Offset c, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: c, radius: radius));
    canvas.drawCircle(c, radius, paint);
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.t != t || old.p != p;
}
