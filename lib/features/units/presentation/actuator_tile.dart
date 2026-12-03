import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/theme/app_theme.dart';
import 'machines/fan_painter.dart';
import 'machines/machine_motion.dart';
import 'machines/pump_painter.dart';

enum ActuatorKind { fan, pump }

/// Fan or pump control card. The animated machine is the centrepiece: the fan
/// spins and blows air, the pump pushes water through its pipes and out of the
/// nozzle. Tapping the machine or the power button toggles it, but only in
/// manual mode while the unit is online.
class ActuatorCard extends StatelessWidget {
  const ActuatorCard({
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

  static const machineHeight = 200.0;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final metal = MachineMetal.of(context);
    final isFan = kind == ActuatorKind.fan;
    final color = isFan ? p.mint : p.water;
    final title = isFan ? s.fan : s.pump;
    final caption = !on
        ? s.standingBy
        : isFan
        ? s.fanRunning
        : s.pumpRunning;
    const led = Color(0xFF22C55E);

    final machine = MachineMotion(
      on: on,
      maxSpeed: isFan ? 15 : 12,
      builder: (context, power, angle, time) => CustomPaint(
        painter: isFan
            ? FanPainter(
                power: power,
                angle: angle,
                time: time,
                blade: color,
                metal: metal,
                led: led,
              )
            : PumpPainter(
                power: power,
                angle: angle,
                time: time,
                water: color,
                motor: Color.lerp(p.water, const Color(0xFF0B2540), 0.45)!,
                metal: metal,
                led: led,
              ),
      ),
    );

    return Semantics(
      container: true,
      label: '$title, ${on ? s.on : s.off}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: on
                ? [color.withValues(alpha: 0.18), color.withValues(alpha: 0.04)]
                : [
                    p.cardBorder.withValues(alpha: 0.10),
                    p.cardBorder.withValues(alpha: 0.03),
                  ],
          ),
          border: Border.all(
            color: on ? color.withValues(alpha: 0.55) : p.cardBorder,
            width: 1.4,
          ),
          boxShadow: on
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.22),
                    blurRadius: 26,
                    offset: const Offset(0, 8),
                  ),
                ]
              : const [],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: p.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusPill(on: on, color: color),
                        ],
                      ),
                      const SizedBox(height: 2),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Text(
                          caption,
                          key: ValueKey(caption),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.muted),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _PowerButton(
                  on: on,
                  enabled: enabled,
                  color: color,
                  onTap: () => onChanged(!on),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: MouseRegion(
                cursor: enabled
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: enabled ? () => onChanged(!on) : null,
                  child: SizedBox(
                    height: machineHeight,
                    child: RepaintBoundary(child: machine),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.cardBorder.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    enabled ? Icons.rule_rounded : Icons.lock_outline_rounded,
                    size: 14,
                    color: p.muted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      rule,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: p.muted),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.on, required this.color});

  final bool on;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: on
            ? color.withValues(alpha: 0.18)
            : p.cardBorder.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        on ? s.on : s.off,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: on ? color : p.muted,
        ),
      ),
    );
  }
}

/// Round power button that glows while the machine runs.
class _PowerButton extends StatelessWidget {
  const _PowerButton({
    required this.on,
    required this.enabled,
    required this.color,
    required this.onTap,
  });

  final bool on;
  final bool enabled;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final fg = on ? Colors.white : (enabled ? color : p.muted);

    return Tooltip(
      message: enabled ? (on ? s.turnOff : s.turnOn) : s.autoHint,
      child: Semantics(
        button: true,
        toggled: on,
        enabled: enabled,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? color : Colors.transparent,
              border: Border.all(
                color: on ? color : (enabled ? color : p.muted),
                width: 2,
              ),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.55),
                        blurRadius: 18,
                      ),
                    ]
                  : const [],
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled ? onTap : null,
                child: Icon(
                  Icons.power_settings_new_rounded,
                  color: fg,
                  size: 26,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
