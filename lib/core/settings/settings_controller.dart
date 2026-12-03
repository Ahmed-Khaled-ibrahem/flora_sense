import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({required this.themeMode, required this.arabic});

  final ThemeMode themeMode;
  final bool arabic;

  AppSettings copyWith({ThemeMode? themeMode, bool? arabic}) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    arabic: arabic ?? this.arabic,
  );
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// Theme and language, remembered in the browser (localStorage).
class SettingsController extends Notifier<AppSettings> {
  static const _themeKey = 'theme';
  static const _arabicKey = 'arabic';

  SharedPreferences? _prefs;

  @override
  AppSettings build() {
    _load();
    return const AppSettings(themeMode: ThemeMode.system, arabic: false);
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      if (!ref.mounted) return;
      final theme = prefs.getString(_themeKey);
      state = AppSettings(
        themeMode: switch (theme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        arabic: prefs.getBool(_arabicKey) ?? false,
      );
    } catch (_) {
      // No storage available (e.g. tests): keep defaults.
    }
  }

  /// [current] is the brightness on screen right now, so "system" flips too.
  void toggleTheme(Brightness current) {
    final next = current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    state = state.copyWith(themeMode: next);
    _prefs?.setString(_themeKey, next == ThemeMode.dark ? 'dark' : 'light');
  }

  void toggleLanguage() {
    state = state.copyWith(arabic: !state.arabic);
    _prefs?.setBool(_arabicKey, state.arabic);
  }
}
