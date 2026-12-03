import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/mqtt_config.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/covering_dialogs.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../application/units_controller.dart';
import '../data/plant_unit.dart';
import 'actuator_tile.dart';
import 'live_plant.dart';
import 'mode_toggle.dart';
import 'radial_gauge.dart';
import 'unit_settings_dialog.dart';
import 'water_tank.dart';

/// Full data and full control for one unit. Stays live while open.
Future<void> showUnitDetails(BuildContext context, String unitId) {
  return CoveringDialogs.track(
    context,
    () => _showUnitDetails(context, unitId),
  );
}

Future<void> _showUnitDetails(BuildContext context, String unitId) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'close',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, _, _) => _UnitDetailsDialog(unitId: unitId),
    transitionBuilder: (context, a, _, child) {
      final curved = CurvedAnimation(parent: a, curve: Curves.easeOutBack);
      return FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: 0.9, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _UnitDetailsDialog extends ConsumerWidget {
  const _UnitDetailsDialog({required this.unitId});

  final String unitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(unitsProvider.select((d) => d.units[unitId]));
    // Rebuild only when online/offline flips, not on every clock tick.
    final alive = ref.watch(
      clockProvider.select(
        (now) => unit?.isAlive(now, MqttConfig.staleAfter) ?? false,
      ),
    );
    final p = FloraPalette.of(context);
    final size = MediaQuery.sizeOf(context);

    if (unit == null) {
      // removed while open
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
      return const SizedBox.shrink();
    }
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 960,
              maxHeight: size.height * 0.92,
            ),
            child: Material(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF0D1A13)
                  : const Color(0xFFFBFDF9),
              borderRadius: BorderRadius.circular(32),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final wide = box.maxWidth >= 760;
                        final left = _Identity(unit: unit, alive: alive);
                        final right = _Controls(unit: unit, alive: alive);
                        if (wide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(width: 300, child: left),
                              const SizedBox(width: 24),
                              Expanded(child: right),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [left, const SizedBox(height: 20), right],
                        );
                      },
                    ),
                  ),
                  PositionedDirectional(
                    top: 12,
                    end: 12,
                    child: IconButton.filledTonal(
                      tooltip: context.s.close,
                      icon: Icon(Icons.close_rounded, color: p.text),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plant picture, name, status, id, last update, settings/remove.
class _Identity extends ConsumerWidget {
  const _Identity({required this.unit, required this.alive});

  final PlantUnit unit;
  final bool alive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final p = FloraPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 260,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                p.water.withValues(alpha: 0.10),
                p.leaf.withValues(alpha: 0.12),
              ],
            ),
          ),
          child: LivePlant(
            soil: unit.soil,
            alive: alive,
            pumpOn: unit.pumpOn,
            fanOn: unit.fanOn,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          unit.name,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: p.text,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            PulseDot(color: alive ? p.mint : p.coral, size: 8, active: alive),
            Text(
              alive ? s.online : s.offline,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: alive ? p.mint : p.coral,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Only this line follows the clock, so only it rebuilds every second.
        Consumer(
          builder: (context, ref, _) => _InfoLine(
            icon: Icons.schedule_rounded,
            text: s.lastUpdate(unit.lastSeen, ref.watch(clockProvider)),
          ),
        ),
        _InfoLine(icon: Icons.memory_rounded, text: unit.mac, ltr: true),
        _InfoLine(
          icon: Icons.wifi_rounded,
          text: unit.rssi == 0 ? '--' : '${unit.rssi} dBm',
          ltr: true,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => showUnitSettings(context, unit, alive: alive),
          icon: const Icon(Icons.tune_rounded),
          label: Text(s.settings),
        ),
        if (!alive) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: p.coral),
            onPressed: () => _confirmForget(context, ref),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(s.forget),
          ),
        ],
      ],
    );
  }

  Future<void> _confirmForget(BuildContext context, WidgetRef ref) async {
    final s = context.s;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.forget),
        content: Text(s.forgetQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.remove),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(unitsProvider.notifier).forget(unit.id);
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text, this.ltr = false});

  final IconData icon;
  final String text;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: p.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              textDirection: ltr ? TextDirection.ltr : null,
              textAlign: TextAlign.start,
              style: TextStyle(color: p.muted, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mode, gauges, tank, fan/pump and LEDs.
class _Controls extends ConsumerWidget {
  const _Controls({required this.unit, required this.alive});

  final PlantUnit unit;
  final bool alive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final u = unit;
    final controller = ref.read(unitsProvider.notifier);
    final canControl = alive && !u.isAuto;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel(s.mode),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 48),
          child: ModeToggle(
            auto: u.isAuto,
            enabled: alive,
            onChanged: (auto) => controller.setMode(u.id, auto),
          ),
        ),
        const SizedBox(height: 22),
        _SectionLabel(s.readings),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: RadialGauge(
                value: u.airTemp,
                min: 0,
                max: 50,
                unit: '°',
                label: s.airTemp,
                color: p.sun,
                icon: Icons.thermostat_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RadialGauge(
                value: u.airHumidity,
                min: 0,
                max: 100,
                unit: '%',
                label: s.humidity,
                color: p.water,
                icon: Icons.cloud_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RadialGauge(
                value: u.soil.toDouble(),
                min: 0,
                max: 100,
                unit: '%',
                label: s.soil,
                color: p.leaf,
                icon: Icons.grass_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _SectionLabel(s.control),
        LayoutBuilder(
          builder: (context, box) {
            final fan = ActuatorCard(
              kind: ActuatorKind.fan,
              on: u.fanOn,
              enabled: canControl,
              rule: s.fanRule(u.tempLow, u.tempHigh),
              onChanged: (v) => controller.setFan(u.id, v),
            );
            final pump = ActuatorCard(
              kind: ActuatorKind.pump,
              on: u.pumpOn,
              enabled: canControl,
              rule: s.pumpRule(u.soilLow, u.soilHigh),
              onChanged: (v) => controller.setPump(u.id, v),
            );
            if (box.maxWidth >= 480) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: fan),
                  const SizedBox(width: 14),
                  Expanded(child: pump),
                ],
              );
            }
            return Column(children: [fan, const SizedBox(height: 14), pump]);
          },
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.cardBorder),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                height: 116,
                child: WaterTank(level: u.water, alarm: u.tankLow),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      u.tankIsLow ? s.tankLow : s.tank,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: u.tankIsLow ? p.coral : p.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _LedRow(tankLow: u.tankIsLow),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: p.muted,
        ),
      ),
    );
  }
}

/// Mirrors the two LEDs on the unit.
class _LedRow extends StatelessWidget {
  const _LedRow({required this.tankLow});

  final bool tankLow;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    Widget led(Color c, bool on) => AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? c : c.withValues(alpha: 0.18),
        boxShadow: on
            ? [BoxShadow(color: c.withValues(alpha: 0.7), blurRadius: 12)]
            : null,
      ),
    );
    return Row(
      children: [
        const SizedBox(width: 8),
        Text(
          'LED',
          style: TextStyle(
            fontSize: 12,
            color: p.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 10),
        led(const Color(0xFF22C55E), !tankLow),
        const SizedBox(width: 8),
        led(const Color(0xFFEF4444), tankLow),
      ],
    );
  }
}
