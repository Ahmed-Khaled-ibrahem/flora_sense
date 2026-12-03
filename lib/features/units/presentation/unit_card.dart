import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/mqtt_config.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../application/units_controller.dart';
import '../data/plant_unit.dart';
import 'live_plant.dart';
import 'machines/fan_glyph.dart';
import 'unit_details_dialog.dart';

/// Read-only summary of one plant. Tap it (or "Details & control") to open
/// the full dialog with all controls.
class UnitCard extends ConsumerStatefulWidget {
  const UnitCard({super.key, required this.unit});

  final PlantUnit unit;

  @override
  ConsumerState<UnitCard> createState() => _UnitCardState();
}

class _UnitCardState extends ConsumerState<UnitCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final u = widget.unit;
    final now = ref.watch(clockProvider);
    final alive = u.isAlive(now, MqttConfig.staleAfter);
    final alert = u.tankIsLow && alive;
    void open() => showUnitDetails(context, u.id);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: open,
        child: AnimatedScale(
          scale: _hover ? 1.015 : 1,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: alert ? p.coral.withValues(alpha: 0.7) : p.cardBorder,
                width: alert ? 1.6 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: (alert ? p.coral : p.leaf).withValues(
                    alpha: _hover ? 0.24 : (alert ? 0.18 : 0.08),
                  ),
                  blurRadius: _hover ? 36 : 22,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // status + mode chips
                Row(
                  children: [
                    _Chip(
                      color: alive ? p.mint : p.coral,
                      leading: PulseDot(
                        color: alive ? p.mint : p.coral,
                        size: 7,
                        active: alive,
                      ),
                      label: alive ? s.online : s.offline,
                    ),
                    const Spacer(),
                    _Chip(
                      color: u.isAuto ? p.leaf : p.sun,
                      leading: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 6,
                          end: 4,
                        ),
                        child: Icon(
                          u.isAuto
                              ? Icons.auto_awesome_rounded
                              : Icons.pan_tool_rounded,
                          size: 14,
                          color: u.isAuto ? p.leaf : p.sun,
                        ),
                      ),
                      label: u.isAuto ? s.auto : s.manual,
                    ),
                  ],
                ),
                // the live plant
                SizedBox(
                  height: 190,
                  child: LivePlant(
                    soil: u.soil,
                    alive: alive,
                    pumpOn: u.pumpOn,
                    fanOn: u.fanOn,
                  ),
                ),
                Text(
                  u.name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.lastUpdate(u.lastSeen, now),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: p.muted),
                ),
                const SizedBox(height: 14),
                // values
                Row(
                  children: [
                    _Value(
                      icon: Icons.thermostat_rounded,
                      color: p.sun,
                      value: u.airTemp == null
                          ? '--'
                          : '${u.airTemp!.toStringAsFixed(1)}°',
                      label: s.airTemp,
                    ),
                    _Value(
                      icon: Icons.cloud_rounded,
                      color: p.water,
                      value: u.airHumidity == null
                          ? '--'
                          : '${u.airHumidity!.round()}%',
                      label: s.humidity,
                    ),
                    _Value(
                      icon: Icons.grass_rounded,
                      color: p.leaf,
                      value: '${u.soil}%',
                      label: s.soil,
                    ),
                    _Value(
                      icon: u.tankIsLow
                          ? Icons.warning_amber_rounded
                          : Icons.water_rounded,
                      color: u.tankIsLow ? p.coral : p.water,
                      value: '${u.water}%',
                      label: s.tank,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // fan / pump status
                Row(
                  children: [
                    Expanded(
                      child: _StateBadge(
                        icon: (c) => FanGlyph(on: u.fanOn, color: c),
                        label: s.fan,
                        on: u.fanOn,
                        color: p.mint,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StateBadge(
                        icon: (c) =>
                            Icon(Icons.water_drop_rounded, size: 16, color: c),
                        label: s.pump,
                        on: u.pumpOn,
                        color: p.water,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  onPressed: open,
                  icon: const Icon(Icons.open_in_full_rounded, size: 18),
                  label: Text(s.details),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.color,
    required this.leading,
    required this.label,
  });

  final Color color;
  final Widget leading;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsetsDirectional.only(end: 12, top: 2, bottom: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              value,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: p.text,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: p.muted),
          ),
        ],
      ),
    );
  }
}

class _StateBadge extends StatelessWidget {
  const _StateBadge({
    required this.icon,
    required this.label,
    required this.on,
    required this.color,
  });

  /// Builds the leading icon in the badge's current colour.
  final Widget Function(Color color) icon;
  final String label;
  final bool on;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final c = on ? color : p.muted;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: c.withValues(alpha: on ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: on ? 0.45 : 0.15)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon(c),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$label · ${on ? s.on : s.off}',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown until the first unit reports in.
class EmptyGarden extends StatelessWidget {
  const EmptyGarden({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);
    return FadeSlideIn(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: p.cardBorder),
        ),
        child: Column(
          children: [
            const SizedBox(
              height: 150,
              child: LivePlant(
                soil: 70,
                alive: true,
                pumpOn: false,
                fanOn: false,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              s.emptyTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: p.text,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                s.emptyBody,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.muted, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
