import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Builds a machine frame from its motion state.
///
/// - [power] 0..1: how hard the machine is running. Eases up when switched on
///   and coasts down when switched off, like a real motor with inertia.
/// - [angle] radians turned so far (already scaled by [power]); drives blades,
///   impellers and water flow.
/// - [time] seconds of running time; drives wind, droplets and vibration.
typedef MachineFrameBuilder = Widget Function(
  BuildContext context,
  double power,
  double angle,
  double time,
);

/// Drives a machine animation. The ticker only runs while the machine is on or
/// still coasting, and not at all when the platform asks for reduced motion.
class MachineMotion extends StatefulWidget {
  const MachineMotion({
    super.key,
    required this.on,
    required this.builder,
    this.maxSpeed = 14,
    this.spinUp = 1.8,
    this.spinDown = 0.9,
  });

  final bool on;
  final MachineFrameBuilder builder;

  /// Radians per second at full power.
  final double maxSpeed;

  /// Higher = reaches full speed / stops sooner.
  final double spinUp;
  final double spinDown;

  @override
  State<MachineMotion> createState() => _MachineMotionState();
}

class _MachineMotionState extends State<MachineMotion>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  late double _power = widget.on ? 1 : 0;
  double _angle = 0;
  double _time = 0;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(MachineMotion old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_reduceMotion) {
      if (_ticker.isActive) _ticker.stop();
      _power = widget.on ? 1 : 0;
      return;
    }
    final needsTicks = widget.on || _power > 0;
    if (needsTicks && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    final target = widget.on ? 1.0 : 0.0;
    final rate = widget.on ? widget.spinUp : widget.spinDown;
    setState(() {
      _power += (target - _power) * (1 - math.exp(-rate * dt));
      _angle += widget.maxSpeed * _power * dt;
      _time += dt;
      if (!widget.on && _power < 0.004) {
        _power = 0;
        _ticker.stop();
      }
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _power, _angle, _time);
}

/// Steel colours for machine parts, light or dark theme.
class MachineMetal {
  const MachineMetal({
    required this.light,
    required this.mid,
    required this.dark,
    required this.shadow,
  });

  final Color light;
  final Color mid;
  final Color dark;
  final Color shadow;

  static const _day = MachineMetal(
    light: Color(0xFFF1F5F8),
    mid: Color(0xFFB7C3CC),
    dark: Color(0xFF6F7F8A),
    shadow: Color(0xFF34424B),
  );

  static const _night = MachineMetal(
    light: Color(0xFFD5DEE4),
    mid: Color(0xFF8D9BA5),
    dark: Color(0xFF4E5C66),
    shadow: Color(0xFF1B252C),
  );

  static MachineMetal of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _night : _day;
}

double frac(double x) => x - x.floorToDouble();

/// Soft round glow that fades to transparent at [radius]. A radial gradient,
/// so it costs far less per frame than a blur filter, especially on the web.
void paintGlow(Canvas canvas, Offset center, double radius, Color color) {
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: center, radius: radius)),
  );
}

/// Soft elliptical floor shadow filling [oval], also without a blur filter.
void paintSoftShadow(Canvas canvas, Rect oval, Color color) {
  canvas
    ..save()
    ..translate(oval.center.dx, oval.center.dy)
    ..scale(1, oval.height / oval.width);
  paintGlow(canvas, Offset.zero, oval.width / 2, color);
  canvas.restore();
}
