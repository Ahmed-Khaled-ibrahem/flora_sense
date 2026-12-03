import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/theme/app_theme.dart';
import 'water_tank.dart';

/// Water tank card, styled like the fan/pump cards: a large animated tank with
/// the level, status, alarm threshold and the unit's two LEDs beside it
/// (stacked below it on narrow screens).
class TankCard extends StatelessWidget {
  const TankCard({super.key, required this.level, required this.alarm});

  /// 0..100
  final int level;

  /// Low-tank alarm threshold, 0..100.
  final int alarm;

  static const _tankSize = Size(130, 180);

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    final low = level <= alarm;
    final color = low ? p.coral : p.water;

    final tank = SizedBox.fromSize(
      size: _tankSize,
      child: WaterTank(level: level, alarm: alarm),
    );
    final info = _TankInfo(level: level, alarm: alarm, low: low, color: color);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            color.withValues(alpha: 0.14),
            color.withValues(alpha: 0.03),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1.4),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 420) {
            return Row(
              children: [
                tank,
                const SizedBox(width: 24),
                Expanded(child: info),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: tank),
              const SizedBox(height: 18),
              info,
            ],
          );
        },
      ),
    );
  }
}

class _TankInfo extends StatelessWidget {
  const _TankInfo({
    required this.level,
    required this.alarm,
    required this.low,
    required this.color,
  });

  final int level;
  final int alarm;
  final bool low;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                s.waterTank,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                low ? s.tankLowShort : s.tankOkShort,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // level, counting up/down smoothly when it changes
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: level.toDouble()),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${v.round()}%',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontSize: 40,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  s.waterLevel,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: p.muted),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            low ? s.tankLow : s.tankOk,
            key: ValueKey(low),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: low ? p.coral : p.text,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Icon(Icons.warning_amber_rounded, size: 16, color: p.coral),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                s.alarmAt(alarm),
                style: TextStyle(fontSize: 12.5, color: p.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          s.unitLeds,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: p.muted,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            _Led(color: const Color(0xFF22C55E), on: !low, label: s.ledWaterOk),
            _Led(color: const Color(0xFFEF4444), on: low, label: s.ledRefill),
          ],
        ),
      ],
    );
  }
}

/// One of the unit's LEDs, lit or dark, with what it means.
class _Led extends StatelessWidget {
  const _Led({required this.color, required this.on, required this.label});

  final Color color;
  final bool on;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 12, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: on
            ? color.withValues(alpha: 0.12)
            : p.cardBorder.withValues(alpha: 0.08),
        border: Border.all(
          color: on ? color.withValues(alpha: 0.45) : p.cardBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? color : color.withValues(alpha: 0.18),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.7),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: on ? p.text : p.muted,
            ),
          ),
        ],
      ),
    );
  }
}
