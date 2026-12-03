import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';

import 'package:mqtt_client/mqtt_browser_client.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:web/web.dart' as web;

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
  Future<String>? _clientId;
  web.BroadcastChannel? _idChannel;
  bool _pageHideHooked = false;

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

    final clientId = await (_clientId ??= _tabClientId());
    if (_disposed) return;
    _hookPageHide();
    // retrying: drop the old client quietly (same ID is reused)
    final old = _client;
    if (old != null) {
      old.onDisconnected = null;
      old.autoReconnect = false;
      old.disconnect();
    }
    final client = MqttBrowserClient(MqttConfig.wsUrl, clientId)
      ..port = MqttConfig.wsPort
      ..websocketProtocols = MqttClientConstants.protocolsSingleDefault
      ..keepAlivePeriod = 20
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

  /// One fixed client ID per browser tab, kept in sessionStorage.
  ///
  /// A reload or hot restart reuses it, so HiveMQ doesn't count a new
  /// session each time. Every tab and device gets its own ID, so any number
  /// can be open at once. "Duplicate tab" copies sessionStorage, so a tab asks
  /// the others (BroadcastChannel) whether its ID is taken and picks a new one
  /// if so.
  Future<String> _tabClientId() async {
    const key = 'florasense.mqttClientId';
    final storage = web.window.sessionStorage;
    final channel = web.BroadcastChannel('florasense-client-ids');
    _idChannel = channel;

    var id = storage.getItem(key);
    if (id != null) {
      var taken = false;
      final askedId = id;
      channel.onmessage = ((web.MessageEvent e) {
        if (e.data.dartify() == 'taken:$askedId') taken = true;
      }).toJS;
      channel.postMessage('ask:$askedId'.toJS);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (taken) id = null;
    }

    final rnd = Random();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final myId =
        id ??
        'flora-web-${List.generate(10, (_) => chars[rnd.nextInt(chars.length)]).join()}';
    storage.setItem(key, myId);

    // answer other tabs asking about our ID
    channel.onmessage = ((web.MessageEvent e) {
      if (e.data.dartify() == 'ask:$myId') {
        channel.postMessage('taken:$myId'.toJS);
      }
    }).toJS;
    return myId;
  }

  /// Say goodbye to the broker when the tab closes or reloads, so the
  /// session ends at once instead of after the keep-alive timeout.
  void _hookPageHide() {
    if (_pageHideHooked) return;
    _pageHideHooked = true;
    web.window.addEventListener(
      'pagehide',
      ((web.Event _) {
        _client?.disconnect();
      }).toJS,
    );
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
    _idChannel?.close();
    _messages.close();
    _status.close();
  }
}
