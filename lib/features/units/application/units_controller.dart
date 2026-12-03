import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/mqtt_config.dart';
import '../data/plant_bus.dart';
import '../data/plant_unit.dart';

/// The MQTT link. Override this in tests with a fake.
final plantBusProvider = Provider<PlantBus>((ref) {
  final bus = createPlantBus();
  ref.onDispose(bus.dispose);
  return bus;
});

class DashboardState {
  const DashboardState({required this.status, required this.units});

  final BusStatus status;

  /// Keyed by unit id (MAC without colons), sorted by name when read.
  final Map<String, PlantUnit> units;

  List<PlantUnit> get sortedUnits =>
      units.values.toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  DashboardState copyWith({BusStatus? status, Map<String, PlantUnit>? units}) =>
      DashboardState(status: status ?? this.status, units: units ?? this.units);
}

final unitsProvider = NotifierProvider<UnitsController, DashboardState>(
  UnitsController.new,
);

/// Turns MQTT messages into [PlantUnit]s and sends commands back.
class UnitsController extends Notifier<DashboardState> {
  late PlantBus _bus;
  final _online = <String, bool>{};

  @override
  DashboardState build() {
    _bus = ref.watch(plantBusProvider);
    final messages = _bus.messages.listen(_onMessage);
    final status = _bus.status.listen((s) {
      if (ref.mounted) state = state.copyWith(status: s);
    });
    ref.onDispose(() {
      messages.cancel();
      status.cancel();
    });
    Future.microtask(_bus.connect);
    return const DashboardState(status: BusStatus.connecting, units: {});
  }

  void _onMessage(BusMessage m) {
    if (!ref.mounted) return;
    if (!m.topic.startsWith(MqttConfig.topicRoot)) return;
    final parts = m.topic.substring(MqttConfig.topicRoot.length).split('/');
    if (parts.length != 2) return;
    final id = parts[0];
    final kind = parts[1];
    final units = Map<String, PlantUnit>.of(state.units);

    if (kind == 'online') {
      if (m.payload.isEmpty) return;
      final online = m.payload.trim() == '1';
      _online[id] = online;
      final unit = units[id];
      if (unit != null) units[id] = unit.copyWith(online: online);
    } else if (kind == 'state') {
      if (m.payload.isEmpty) {
        units.remove(id); // retained message cleared ("forget unit")
      } else {
        try {
          final json = jsonDecode(m.payload);
          if (json is! Map<String, dynamic>) return;
          units[id] = PlantUnit.fromJson(
            id,
            json,
            online: _online[id] ?? true,
            // a saved copy is old data: keep the last live time we know of
            lastSeen: m.retained ? units[id]?.lastSeen : DateTime.now(),
          );
        } on FormatException {
          return;
        }
      }
    } else {
      return;
    }
    state = state.copyWith(units: units);
  }

  // ---------------------------------------------------------------- commands

  void _send(String id, Map<String, Object?> cmd) =>
      _bus.publish(MqttConfig.cmdTopic(id), jsonEncode(cmd));

  /// Shows the change at once; the ESP's next state message confirms it.
  void _optimistic(String id, PlantUnit Function(PlantUnit) change) {
    final unit = state.units[id];
    if (unit == null) return;
    state = state.copyWith(units: {...state.units, id: change(unit)});
  }

  void setMode(String id, bool auto) {
    final mode = auto ? 'auto' : 'manual';
    _optimistic(id, (u) => u.copyWith(mode: mode));
    _send(id, {'mode': mode});
  }

  void setFan(String id, bool on) {
    _optimistic(id, (u) => u.copyWith(fanOn: on));
    _send(id, {'fan': on});
  }

  void setPump(String id, bool on) {
    _optimistic(id, (u) => u.copyWith(pumpOn: on));
    _send(id, {'pump': on});
  }

  void saveSettings(
    String id, {
    required String name,
    required int soilLow,
    required int soilHigh,
    required double tempLow,
    required double tempHigh,
    required int tankLow,
  }) {
    _optimistic(
      id,
      (u) => u.copyWith(
        name: name,
        soilLow: soilLow,
        soilHigh: soilHigh,
        tempLow: tempLow,
        tempHigh: tempHigh,
        tankLow: tankLow,
      ),
    );
    _send(id, {
      'name': name,
      'soilLow': soilLow,
      'soilHigh': soilHigh,
      'tempLow': tempLow,
      'tempHigh': tempHigh,
      'tankLow': tankLow,
    });
  }

  /// Removes an offline unit by clearing its retained messages on the broker.
  void forget(String id) {
    _bus.publish(MqttConfig.stateTopic(id), '', retain: true);
    _bus.publish(MqttConfig.onlineTopic(id), '', retain: true);
    _online.remove(id);
    state = state.copyWith(units: {...state.units}..remove(id));
  }
}

/// Ticks once a second, for "updated 3 s ago" and offline detection.
final clockProvider = NotifierProvider<ClockController, DateTime>(
  ClockController.new,
);

class ClockController extends Notifier<DateTime> {
  @override
  DateTime build() {
    final timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => state = DateTime.now(),
    );
    ref.onDispose(timer.cancel);
    return DateTime.now();
  }
}
