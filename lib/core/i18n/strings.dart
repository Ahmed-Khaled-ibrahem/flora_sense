import 'package:material_ui/material_ui.dart';

/// All UI text in English and Arabic. Read with `context.s`.
class S {
  const S(this.ar);

  final bool ar;

  String _t(String en, String arabic) => ar ? arabic : en;

  // hero
  String get appName => 'FloraSense';
  String versionLabel(String v) => _t('v$v', 'الإصدار $v');
  String get tagline => _t('Smart care for every plant', 'رعاية ذكية لكل نبتة');
  String get heroBody => _t(
    'Live soil, air and water readings from each ESP32 unit, with automatic '
        'watering and cooling you can take over any time.',
    'قراءات حيّة للتربة والهواء والمياه من كل وحدة ESP32، مع ري وتبريد '
        'تلقائي يمكنك التحكم فيه يدويًا في أي وقت.',
  );
  String get plants => _t('Plants', 'النباتات');
  String get onlineCount => _t('Online', 'متصل');
  String get alerts => _t('Low tanks', 'خزانات منخفضة');
  String get yourGarden => _t('Your garden', 'حديقتك');
  String get toggleTheme => _t('Toggle theme', 'تبديل المظهر');
  String get language => _t('العربية', 'English');

  // connection
  String get connected => _t('Live', 'متصل الآن');
  String get connecting => _t('Connecting…', 'جارٍ الاتصال…');
  String get disconnected =>
      _t('Offline – retrying', 'غير متصل – إعادة المحاولة');

  // empty
  String get emptyTitle => _t('Waiting for plants', 'في انتظار النباتات');
  String get emptyBody => _t(
    'Power on an ESP32 unit. It appears here as soon as it sends its first reading.',
    'شغّل وحدة ESP32، وستظهر هنا فور إرسال أول قراءة.',
  );

  // card
  String get auto => _t('Auto', 'تلقائي');
  String get manual => _t('Manual', 'يدوي');
  String get airTemp => _t('Air temp', 'حرارة الهواء');
  String get humidity => _t('Humidity', 'الرطوبة');
  String get soil => _t('Soil', 'التربة');
  String get tank => _t('Tank', 'الخزان');
  String get tankLow => _t('Refill tank', 'املأ الخزان');
  String get waterTank => _t('Water tank', 'خزان المياه');
  String get waterLevel => _t('Water level', 'مستوى الماء');
  String get tankOk => _t('Enough water', 'الماء كافٍ');
  String get tankOkShort => _t('OK', 'جيد');
  String get tankLowShort => _t('LOW', 'منخفض');
  String alarmAt(int percent) =>
      _t('Low alarm at $percent%', 'تنبيه الانخفاض عند $percent%');
  String get unitLeds => _t('Unit lights', 'أضواء الوحدة');
  String get ledWaterOk => _t('Water OK', 'الماء كافٍ');
  String get ledRefill => _t('Refill', 'إعادة الملء');
  String get fan => _t('Fan', 'المروحة');
  String get pump => _t('Pump', 'المضخة');
  String get fanRunning => _t('Blowing cool air', 'تنفث هواءً باردًا');
  String get pumpRunning =>
      _t('Pumping water to the plant', 'تضخ الماء إلى النبتة');
  String get standingBy => _t('Standing by', 'في وضع الاستعداد');
  String get turnOn => _t('Turn on', 'تشغيل');
  String get turnOff => _t('Turn off', 'إيقاف');
  String get on => _t('ON', 'يعمل');
  String get off => _t('OFF', 'متوقف');
  String get offline => _t('Offline', 'غير متصل');
  String get online => _t('Online', 'متصل');
  String get autoHint => _t(
    'Switch to Manual to control this yourself',
    'انتقل إلى الوضع اليدوي للتحكم بنفسك',
  );
  String get settings => _t('Plant settings', 'إعدادات النبتة');
  String get forget => _t('Remove unit', 'إزالة الوحدة');
  String get forgetQuestion => _t(
    'Remove this offline unit from the dashboard? It comes back if it reconnects.',
    'إزالة هذه الوحدة غير المتصلة من اللوحة؟ ستعود إذا اتصلت مجددًا.',
  );
  String get details => _t('Details & control', 'التفاصيل والتحكم');
  String get autoDesc => _t(
    'The unit waters and cools the plant using your thresholds',
    'الوحدة تروي النبتة وتبرّدها حسب الحدود التي حددتها',
  );
  String get manualDesc => _t(
    'You switch the fan and pump yourself',
    'أنت تشغّل المروحة والمضخة بنفسك',
  );
  String get waitingLive => _t('Waiting for live data', 'في انتظار بيانات حية');
  String get mode => _t('Mode', 'الوضع');
  String get readings => _t('Live readings', 'القراءات الحية');
  String get control => _t('Control', 'التحكم');
  String get unitId => _t('Unit ID', 'معرّف الوحدة');
  String get close => _t('Close', 'إغلاق');

  /// "Updated 12s ago · 20:41:05", or the waiting text when no live data yet.
  String lastUpdate(DateTime? seen, DateTime now) {
    if (seen == null) return waitingLive;
    String two(int v) => v.toString().padLeft(2, '0');
    final clock = '${two(seen.hour)}:${two(seen.minute)}:${two(seen.second)}';
    final secs = now.difference(seen).inSeconds;
    return '${updatedAgo(secs < 0 ? 0 : secs)} · $clock';
  }

  String updatedAgo(int seconds) {
    if (seconds < 5) return _t('Updated just now', 'تم التحديث الآن');
    if (seconds < 60) {
      return _t('Updated ${seconds}s ago', 'آخر تحديث منذ $seconds ث');
    }
    final m = seconds ~/ 60;
    if (m < 60) return _t('Updated ${m}m ago', 'آخر تحديث منذ $m د');
    final h = m ~/ 60;
    return _t('Updated ${h}h ago', 'آخر تحديث منذ $h س');
  }

  String fanRule(double low, double high) => _t(
    'ON ≥ ${high.toStringAsFixed(1)}°  ·  OFF ≤ ${low.toStringAsFixed(1)}°',
    'تعمل ≥ ${high.toStringAsFixed(1)}°  ·  تتوقف ≤ ${low.toStringAsFixed(1)}°',
  );
  String pumpRule(int low, int high) =>
      _t('ON ≤ $low%  ·  OFF ≥ $high%', 'تعمل ≤ $low%  ·  تتوقف ≥ $high%');

  // settings dialog
  String get plantName => _t('Plant name', 'اسم النبتة');
  String get soilRange => _t('Soil moisture (pump)', 'رطوبة التربة (المضخة)');
  String get soilRangeHelp => _t(
    'Pump starts at the low value and stops at the high value.',
    'تبدأ المضخة عند القيمة الدنيا وتتوقف عند القيمة العليا.',
  );
  String get tempRange => _t('Air temperature (fan)', 'حرارة الهواء (المروحة)');
  String get tempRangeHelp => _t(
    'Fan starts at the high value and stops at the low value.',
    'تبدأ المروحة عند القيمة العليا وتتوقف عند القيمة الدنيا.',
  );
  String get tankAlarm =>
      _t('Low tank alarm (red LED)', 'تنبيه انخفاض الخزان (الضوء الأحمر)');
  String get low => _t('Low', 'أدنى');
  String get high => _t('High', 'أعلى');
  String get cancel => _t('Cancel', 'إلغاء');
  String get save => _t('Save to unit', 'حفظ في الوحدة');
  String get remove => _t('Remove', 'إزالة');
  String get offlineSaveHint => _t(
    'Unit is offline. Changes are sent when it is online.',
    'الوحدة غير متصلة. لن تصل التغييرات إلا وهي متصلة.',
  );
}

/// Puts [S] and the text direction into the tree.
class L10n extends InheritedWidget {
  const L10n({super.key, required this.strings, required super.child});

  final S strings;

  static S of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<L10n>()?.strings ??
      const S(false);

  @override
  bool updateShouldNotify(L10n oldWidget) => oldWidget.strings.ar != strings.ar;
}

extension L10nX on BuildContext {
  S get s => L10n.of(this);
}
