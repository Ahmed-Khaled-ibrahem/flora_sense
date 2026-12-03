import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:mqtt_client/mqtt_browser_client.dart';
import 'package:mqtt_client/mqtt_client.dart';

import '../../../core/config/mqtt_config.dart';
import 'plant_bus.dart';

PlantBus createPlantBus() => _HiveMqPlantBus();

/// HiveMQ Cloud over secure WebSocket (wss://host:8884/mqtt).
class _HiveMqPlantBus implements PlantBus {
  final _messages = StreamController<BusMessage>.broadcast();
  final _status = StreamController<BusStatus>.broadcast();

  MqttBrowserClient? _client;
  StreamSubscription<dynamic>? _updates;
  Timer? _retryTimer;
  bool _disposed = false;

  @override
  Stream<BusMessage> get messages => _messages.stream;

  @override
  Stream<BusStatus> get status => _status.stream;

  void _emit(BusStatus s) {
    if (!_disposed) _status.add(s);
  }

  @override
  Future<void> connect() async {
    if (_disposed) return;
    _emit(BusStatus.connecting);

    final clientId =
        'flora-web-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(9999)}';
    final client = MqttBrowserClient(MqttConfig.wsUrl, clientId)
      ..port = MqttConfig.wsPort
      ..websocketProtocols = MqttClientConstants.protocolsSingleDefault
      ..keepAlivePeriod = 30
      ..autoReconnect = true
      ..connectionMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          .startClean();
    client.setProtocolV311();
    client.logging(on: false);
    client.onConnected = () => _emit(BusStatus.connected);
    client.onAutoReconnect = () => _emit(BusStatus.connecting);
    client.onAutoReconnected = () => _emit(BusStatus.connected);
    client.onDisconnected = () => _emit(BusStatus.disconnected);
    _client = client;

    try {
      await client.connect(MqttConfig.username, MqttConfig.password);
    } catch (_) {
      client.disconnect();
      _emit(BusStatus.disconnected);
      _scheduleRetry();
      return;
    }

    if (client.connectionStatus?.state != MqttConnectionState.connected) {
      client.disconnect();
      _emit(BusStatus.disconnected);
      _scheduleRetry();
      return;
    }

    _emit(BusStatus.connected);
    client.subscribe(MqttConfig.stateWildcard, MqttQos.atLeastOnce);
    client.subscribe(MqttConfig.onlineWildcard, MqttQos.atLeastOnce);

    _updates?.cancel();
    _updates = client.updates?.listen((events) {
      for (final event in events) {
        final message = event.payload;
        if (message is! MqttPublishMessage) continue;
        final text = utf8.decode(
          message.payload.message.toList(),
          allowMalformed: true,
        );
        final retained = message.header?.retain ?? false;
        if (!_disposed) {
          _messages.add(BusMessage(event.topic, text, retained: retained));
        }
      }
    });
  }

  void _scheduleRetry() {
    if (_disposed) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 5), connect);
  }

  @override
  void publish(String topic, String payload, {bool retain = false}) {
    final client = _client;
    if (client == null ||
        client.connectionStatus?.state != MqttConnectionState.connected) {
      return;
    }
    final builder = MqttClientPayloadBuilder()..addUTF8String(payload);
    client.publishMessage(
      topic,
      MqttQos.atLeastOnce,
      builder.payload!,
      retain: retain,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    _updates?.cancel();
    _client?.disconnect();
    _messages.close();
    _status.close();
  }
}
