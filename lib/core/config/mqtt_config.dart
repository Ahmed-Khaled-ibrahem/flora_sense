/// Broker settings come from `.env` at build time:
///   flutter run -d chrome --dart-define-from-file=.env
/// See `.env.example`. Never hard-code credentials here.
abstract final class MqttConfig {
  static const host = String.fromEnvironment('MQTT_HOST');

  /// HiveMQ Cloud WebSocket (TLS) port. Browsers can only use WebSockets.
  static const wsPort = int.fromEnvironment('MQTT_WS_PORT', defaultValue: 8884);

  static const username = String.fromEnvironment(
    'MQTT_USER',
    defaultValue: 'dashboard',
  );
  static const password = String.fromEnvironment('MQTT_PASS');

  static String get wsUrl => 'wss://$host/mqtt';

  /// Must match TOPIC_ROOT in esp32code/flora_unit/config.h.
  static const topicRoot = 'florasense/units/';

  static String stateTopic(String id) => '$topicRoot$id/state';
  static String onlineTopic(String id) => '$topicRoot$id/online';
  static String cmdTopic(String id) => '$topicRoot$id/cmd';

  static const stateWildcard = '${topicRoot}+/state';
  static const onlineWildcard = '${topicRoot}+/online';

  /// A unit counts as offline when no state arrived for this long
  /// (the ESP publishes every 5 s).
  static const staleAfter = Duration(seconds: 20);
}
