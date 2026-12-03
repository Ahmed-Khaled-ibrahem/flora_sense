/// One ESP32 unit (one plant), as last reported on its `state` topic.
class PlantUnit {
  const PlantUnit({
    required this.id,
    required this.mac,
    required this.name,
    required this.airTemp,
    required this.airHumidity,
    required this.soil,
    required this.water,
    required this.fanOn,
    required this.pumpOn,
    required this.mode,
    required this.soilLow,
    required this.soilHigh,
    required this.tempLow,
    required this.tempHigh,
    required this.tankLow,
    required this.rssi,
    required this.online,
    required this.lastSeen,
  });

  final String id;
  final String mac;
  final String name;

  /// Null while the DHT11 has not given a valid reading.
  final double? airTemp;
  final double? airHumidity;

  /// 0..100 %
  final int soil;
  final int water;

  final bool fanOn;
  final bool pumpOn;

  /// 'auto' or 'manual'
  final String mode;

  final int soilLow;
  final int soilHigh;
  final double tempLow;
  final double tempHigh;
  final int tankLow;

  final int rssi;

  /// From the retained `online` topic (the ESP's last will sets it to false).
  final bool online;

  /// When the last LIVE reading arrived. Null when only the broker's saved
  /// copy has been seen since the page loaded.
  final DateTime? lastSeen;

  bool get isAuto => mode == 'auto';
  bool get tankIsLow => water <= tankLow;

  /// Online flag AND a recent message.
  bool isAlive(DateTime now, Duration staleAfter) =>
      online &&
      lastSeen != null &&
      now.difference(lastSeen!) < staleAfter;

  factory PlantUnit.fromJson(
    String id,
    Map<String, dynamic> j, {
    required bool online,
    required DateTime? lastSeen,
  }) {
    double? d(Object? v) => v is num ? v.toDouble() : null;
    int i(Object? v, int fallback) => v is num ? v.round() : fallback;

    return PlantUnit(
      id: id,
      mac: (j['mac'] as String?) ?? id,
      name: (j['name'] as String?) ?? id,
      airTemp: d(j['temp']),
      airHumidity: d(j['hum']),
      soil: i(j['soil'], 0).clamp(0, 100),
      water: i(j['water'], 0).clamp(0, 100),
      fanOn: j['fan'] == true,
      pumpOn: j['pump'] == true,
      mode: j['mode'] == 'manual' ? 'manual' : 'auto',
      soilLow: i(j['soilLow'], 30),
      soilHigh: i(j['soilHigh'], 60),
      tempLow: d(j['tempLow']) ?? 26,
      tempHigh: d(j['tempHigh']) ?? 30,
      tankLow: i(j['tankLow'], 20),
      rssi: i(j['rssi'], 0),
      online: online,
      lastSeen: lastSeen,
    );
  }

  PlantUnit copyWith({
    String? name,
    bool? fanOn,
    bool? pumpOn,
    String? mode,
    int? soilLow,
    int? soilHigh,
    double? tempLow,
    double? tempHigh,
    int? tankLow,
    bool? online,
  }) {
    return PlantUnit(
      id: id,
      mac: mac,
      name: name ?? this.name,
      airTemp: airTemp,
      airHumidity: airHumidity,
      soil: soil,
      water: water,
      fanOn: fanOn ?? this.fanOn,
      pumpOn: pumpOn ?? this.pumpOn,
      mode: mode ?? this.mode,
      soilLow: soilLow ?? this.soilLow,
      soilHigh: soilHigh ?? this.soilHigh,
      tempLow: tempLow ?? this.tempLow,
      tempHigh: tempHigh ?? this.tempHigh,
      tankLow: tankLow ?? this.tankLow,
      rssi: rssi,
      online: online ?? this.online,
      lastSeen: lastSeen,
    );
  }
}
