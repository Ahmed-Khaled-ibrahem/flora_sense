import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const _seed = Color(0xFF2E7D32); // leaf green

  static final light = ThemeData(colorScheme: .fromSeed(seedColor: _seed));

  static final dark = ThemeData(
    colorScheme: .fromSeed(seedColor: _seed, brightness: .dark),
  );
}
