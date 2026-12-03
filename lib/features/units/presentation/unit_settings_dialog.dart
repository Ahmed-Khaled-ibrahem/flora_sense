import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../application/units_controller.dart';
import '../data/plant_unit.dart';

/// Name + double thresholds, saved on the ESP (Preferences) via MQTT.
Future<void> showUnitSettings(
  BuildContext context,
  PlantUnit unit, {
  required bool alive,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _UnitSettingsDialog(unit: unit, alive: alive),
  );
}

class _UnitSettingsDialog extends ConsumerStatefulWidget {
  const _UnitSettingsDialog({required this.unit, required this.alive});

  final PlantUnit unit;
  final bool alive;

  @override
  ConsumerState<_UnitSettingsDialog> createState() =>
      _UnitSettingsDialogState();
}

class _UnitSettingsDialogState extends ConsumerState<_UnitSettingsDialog> {
  static const _tempMin = 10.0;
  static const _tempMax = 45.0;

  late final _name = TextEditingController(text: widget.unit.name);
  late RangeValues _soil = RangeValues(
    widget.unit.soilLow.clamp(0, 100).toDouble(),
    widget.unit.soilHigh.clamp(0, 100).toDouble(),
  );
  late RangeValues _temp = RangeValues(
    widget.unit.tempLow.clamp(_tempMin, _tempMax),
    widget.unit.tempHigh.clamp(_tempMin, _tempMax),
  );
  late double _tank = widget.unit.tankLow.clamp(0, 60).toDouble();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim().isEmpty
        ? widget.unit.name
        : _name.text.trim();
    var soilLow = _soil.start.round();
    var soilHigh = _soil.end.round();
    if (soilHigh <= soilLow) soilHigh = (soilLow + 1).clamp(1, 100);
    if (soilLow >= soilHigh) soilLow = soilHigh - 1;
    var tempLow = _temp.start;
    var tempHigh = _temp.end;
    if (tempHigh <= tempLow) tempHigh = tempLow + 0.5;

    ref
        .read(unitsProvider.notifier)
        .saveSettings(
          widget.unit.id,
          name: name.length > 40 ? name.substring(0, 40) : name,
          soilLow: soilLow,
          soilHigh: soilHigh,
          tempLow: tempLow,
          tempHigh: tempHigh,
          tankLow: _tank.round(),
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);

    return Dialog(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF0F1E16)
          : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.tune_rounded, color: p.leaf),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.settings,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: p.text,
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  widget.unit.mac,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: p.muted,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              if (!widget.alive) ...[
                const SizedBox(height: 12),
                _Note(text: s.offlineSaveHint, color: p.coral),
              ],
              const SizedBox(height: 20),
              TextField(
                controller: _name,
                maxLength: 40,
                decoration: InputDecoration(
                  labelText: s.plantName,
                  prefixIcon: const Icon(Icons.local_florist_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _SectionTitle(
                icon: Icons.water_drop_rounded,
                color: p.water,
                title: s.soilRange,
                help: s.soilRangeHelp,
              ),
              _RangeLabels(
                low: '${s.low}: ${_soil.start.round()}%',
                high: '${s.high}: ${_soil.end.round()}%',
              ),
              RangeSlider(
                values: _soil,
                min: 0,
                max: 100,
                divisions: 100,
                activeColor: p.water,
                labels: RangeLabels(
                  '${_soil.start.round()}%',
                  '${_soil.end.round()}%',
                ),
                onChanged: (v) => setState(() => _soil = v),
              ),
              const SizedBox(height: 8),
              _SectionTitle(
                icon: Icons.thermostat_rounded,
                color: p.sun,
                title: s.tempRange,
                help: s.tempRangeHelp,
              ),
              _RangeLabels(
                low: '${s.low}: ${_temp.start.toStringAsFixed(1)}°C',
                high: '${s.high}: ${_temp.end.toStringAsFixed(1)}°C',
              ),
              RangeSlider(
                values: _temp,
                min: _tempMin,
                max: _tempMax,
                divisions: ((_tempMax - _tempMin) * 2).round(),
                activeColor: p.sun,
                labels: RangeLabels(
                  _temp.start.toStringAsFixed(1),
                  _temp.end.toStringAsFixed(1),
                ),
                onChanged: (v) => setState(() => _temp = v),
              ),
              const SizedBox(height: 8),
              _SectionTitle(
                icon: Icons.warning_amber_rounded,
                color: p.coral,
                title: s.tankAlarm,
              ),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _tank,
                      min: 0,
                      max: 60,
                      divisions: 60,
                      activeColor: p.coral,
                      label: '${_tank.round()}%',
                      onChanged: (v) => setState(() => _tank = v),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      '${_tank.round()}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(s.cancel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save_rounded),
                    label: Text(s.save),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.color,
    required this.title,
    this.help,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? help;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.text),
                ),
              ),
            ],
          ),
          if (help != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 26, top: 2),
              child: Text(
                help!,
                style: TextStyle(fontSize: 12, color: p.muted),
              ),
            ),
        ],
      ),
    );
  }
}

class _RangeLabels extends StatelessWidget {
  const _RangeLabels({required this.low, required this.high});

  final String low;
  final String high;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    final style = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: p.text,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 8, 8, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(low, style: style),
          Text(high, style: style),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
