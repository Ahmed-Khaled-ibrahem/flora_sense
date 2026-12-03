import 'dart:async';

import 'plant_bus.dart';

/// Used outside the browser (unit tests): never connects.
PlantBus createPlantBus() => _StubPlantBus();

class _StubPlantBus implements PlantBus {
  final _messages = StreamController<BusMessage>.broadcast();
  final _status = StreamController<BusStatus>.broadcast();

  @override
  Stream<BusMessage> get messages => _messages.stream;

  @override
  Stream<BusStatus> get status => _status.stream;

  @override
  Future<void> connect() async => _status.add(BusStatus.disconnected);

  @override
  void publish(String topic, String payload, {bool retain = false}) {}

  @override
  void dispose() {
    _messages.close();
    _status.close();
  }
}
