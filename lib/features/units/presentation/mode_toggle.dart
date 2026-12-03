import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/theme/app_theme.dart';

/// Big Auto / Manual switch.
/// Auto: green track with moving "working" stripes and a spinning gear knob.
/// Manual: orange track, the knob springs across and shows a tapping hand.
class ModeToggle extends StatefulWidget {
  const ModeToggle({
    super.key,
    required this.auto,
    required this.enabled,
    required this.onChanged,
  });

  final bool auto;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  State<ModeToggle> createState() => _ModeToggleState();
}

class _ModeToggleState extends State<ModeToggle>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();

  bool _pressed = false;

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final auto = widget.auto;
    const height = 60.0;

    final colors = auto ? [p.leaf, p.mint] : [p.sun, const Color(0xFFF97316)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: widget.enabled ? 1 : 0.5,
          child: GestureDetector(
            onTapDown: widget.enabled
                ? (_) => setState(() => _pressed = true)
                : null,
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: widget.enabled
                ? (_) {
                    setState(() => _pressed = false);
                    widget.onChanged(!auto);
                  }
                : null,
            child: MouseRegion(
              cursor: widget.enabled
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              child: AnimatedScale(
                scale: _pressed ? 0.97 : 1,
                duration: const Duration(milliseconds: 120),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  height: height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height),
                    gradient: LinearGradient(colors: colors),
                    boxShadow: [
                      BoxShadow(
                        color: colors.last.withValues(alpha: 0.45),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(height),
                    child: Stack(
                      children: [
                        // stripes move while the plant runs itself
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: _loop,
                              builder: (context, _) => CustomPaint(
                                painter: _StripesPainter(
                                  auto ? _loop.value : 0,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // label on the free side
                        AnimatedAlign(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutCubic,
                          alignment: auto
                              ? AlignmentDirectional.centerEnd
                              : AlignmentDirectional.centerStart,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              transitionBuilder: (child, a) => FadeTransition(
                                opacity: a,
                                child: SlideTransition(
                                  position: Tween(
                                    begin: const Offset(0, 0.6),
                                    end: Offset.zero,
                                  ).animate(a),
                                  child: child,
                                ),
                              ),
                              child: Row(
                                key: ValueKey(auto),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    auto
                                        ? Icons.auto_awesome_rounded
                                        : Icons.pan_tool_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    auto ? s.auto : s.manual,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.5,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // the knob springs across
                        AnimatedAlign(
                          duration: const Duration(milliseconds: 750),
                          curve: Curves.elasticOut,
                          alignment: auto
                              ? AlignmentDirectional.centerStart
                              : AlignmentDirectional.centerEnd,
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Container(
                              width: height - 10,
                              height: height - 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: RepaintBoundary(
                                child: AnimatedBuilder(
                                  animation: _loop,
                                  builder: (context, _) => auto
                                      ? Transform.rotate(
                                          angle: _loop.value * 2 * math.pi,
                                          child: Icon(
                                            Icons.settings_rounded,
                                            color: colors.first,
                                            size: 28,
                                          ),
                                        )
                                      : Transform.translate(
                                          offset: Offset(
                                            0,
                                            -3 *
                                                math
                                                    .sin(
                                                      _loop.value * 4 * math.pi,
                                                    )
                                                    .abs(),
                                          ),
                                          child: Icon(
                                            Icons.touch_app_rounded,
                                            color: colors.last,
                                            size: 28,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            auto ? s.autoDesc : s.manualDesc,
            key: ValueKey(auto),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: p.muted),
          ),
        ),
      ],
    );
  }
}

class _StripesPainter extends CustomPainter {
  _StripesPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 22.0;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 9;
    final shift = t * gap * 2;
    for (
      double x = -size.height - gap * 2;
      x < size.width + gap;
      x += gap * 2
    ) {
      canvas.drawLine(
        Offset(x + shift, size.height),
        Offset(x + shift + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StripesPainter old) => old.t != t;
}
