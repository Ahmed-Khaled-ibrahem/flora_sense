import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/theme/app_theme.dart';

enum ActuatorKind { fan, pump }

/// Fan or pump row: animated icon, ON/OFF, auto rule, and a switch that only
/// works in manual mode.
class ActuatorTile extends StatelessWidget {
  const ActuatorTile({
    super.key,
    required this.kind,
    required this.on,
    required this.enabled,
    required this.rule,
    required this.onChanged,
  });

  final ActuatorKind kind;
  final bool on;

  /// False in auto mode or when the unit is offline.
  final bool enabled;
  final String rule;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final color = kind == ActuatorKind.fan ? p.mint : p.water;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: on ? color.withValues(alpha: 0.14) : p.cardBorder.withValues(alpha: 0.08),
        border: Border.all(
          color: on ? color.withValues(alpha: 0.5) : p.cardBorder,
        ),
      ),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 36,
            child: kind == ActuatorKind.fan
                ? _SpinningFan(on: on, color: on ? color : p.muted)
                : _PumpIcon(on: on, color: on ? color : p.muted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      kind == ActuatorKind.fan ? s.fan : s.pump,
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.text),
                    ),
                    const SizedBox(width: 6),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        on ? s.on : s.off,
                        key: ValueKey(on),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: on ? color : p.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  rule,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: p.muted),
                ),
              ],
            ),
          ),
          if (enabled)
            Switch(value: on, activeTrackColor: color, onChanged: onChanged)
          else
            Tooltip(
              message: s.autoHint,
              child: Switch(
                value: on,
                activeTrackColor: color,
                onChanged: null,
              ),
            ),
        ],
      ),
    );
  }
}

class _SpinningFan extends StatefulWidget {
  const _SpinningFan({required this.on, required this.color});

  final bool on;
  final Color color;

  @override
  State<_SpinningFan> createState() => _SpinningFanState();
}

class _SpinningFanState extends State<_SpinningFan>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void initState() {
    super.initState();
    if (widget.on) _c.repeat();
  }

  @override
  void didUpdateWidget(_SpinningFan old) {
    super.didUpdateWidget(old);
    if (widget.on && !_c.isAnimating) _c.repeat();
    if (!widget.on && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _c,
      child: Icon(Icons.toys_rounded, color: widget.color, size: 30),
    );
  }
}

/// A drop that falls and splashes while the pump runs.
class _PumpIcon extends StatefulWidget {
  const _PumpIcon({required this.on, required this.color});

  final bool on;
  final Color color;

  @override
  State<_PumpIcon> createState() => _PumpIconState();
}

class _PumpIconState extends State<_PumpIcon>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.on) _c.repeat();
  }

  @override
  void didUpdateWidget(_PumpIcon old) {
    super.didUpdateWidget(old);
    if (widget.on && !_c.isAnimating) _c.repeat();
    if (!widget.on && _c.isAnimating) {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            if (widget.on)
              Container(
                width: 8 + 26 * t,
                height: 8 + 26 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.color.withValues(alpha: 1 - t),
                    width: 2,
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(0, widget.on ? -6 + 6 * math.sin(t * math.pi) : 0),
              child: Icon(Icons.water_drop_rounded, color: widget.color, size: 26),
            ),
          ],
        );
      },
    );
  }
}
