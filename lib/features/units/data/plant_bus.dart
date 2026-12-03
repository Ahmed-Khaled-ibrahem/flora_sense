import 'plant_bus_stub.dart'
    if (dart.library.js_interop) 'plant_bus_web.dart'
    as impl;

/// Connection state of the MQTT link.
enum BusStatus { connecting, connected, disconnected }

/// One MQTT message as text.
class BusMessage {
  const BusMessage(this.topic, this.payload, {this.retained = false});
  final String topic;
  final String payload;

  /// True when the broker sent a saved (retained) copy on subscribe, i.e.
  /// old data, not a live reading.
  final bool retained;
}

/// The messaging link between the dashboard and the ESP32 units.
///
/// The real implementation (HiveMQ over secure WebSocket) only exists on the
/// web; tests and other platforms get a no-op stub.
abstract class PlantBus {
  Stream<BusMessage> get messages;
  Stream<BusStatus> get status;

  /// Connects and keeps retrying in the background until [dispose].
  Future<void> connect();

  void publish(String topic, String payload, {bool retain = false});

  void dispose();
}

PlantBus createPlantBus() => impl.createPlantBus();
