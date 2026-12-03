import 'package:material_ui/material_ui.dart';

/// FloraSense colours, picked by brightness: `FloraPalette.of(context)`.
class FloraPalette {
  const FloraPalette({
    required this.bg,
    required this.card,
    required this.cardBorder,
    required this.text,
    required this.muted,
    required this.leaf,
    required this.mint,
    required this.water,
    required this.sun,
    required this.coral,
    required this.blobA,
    required this.blobB,
    required this.blobC,
  });

  final Color bg;
  final Color card;
  final Color cardBorder;
  final Color text;
  final Color muted;
  final Color leaf;
  final Color mint;
  final Color water;
  final Color sun;
  final Color coral;
  final Color blobA;
  final Color blobB;
  final Color blobC;

  static const light = FloraPalette(
    bg: Color(0xFFF2F7EE),
    card: Color(0xD9FFFFFF),
    cardBorder: Color(0x1F1B4332),
    text: Color(0xFF12261B),
    muted: Color(0xFF5C7265),
    leaf: Color(0xFF239A55),
    mint: Color(0xFF2CCB8A),
    water: Color(0xFF1E9BE0),
    sun: Color(0xFFF59E0B),
    coral: Color(0xFFEF4F5A),
    blobA: Color(0x664ADE80),
    blobB: Color(0x5538BDF8),
    blobC: Color(0x44FBBF24),
  );

  static const dark = FloraPalette(
    bg: Color(0xFF06110B),
    card: Color(0xCC0F1E16),
    cardBorder: Color(0x24FFFFFF),
    text: Color(0xFFE6F4EA),
    muted: Color(0xFF8CA697),
    leaf: Color(0xFF4ADE80),
    mint: Color(0xFF34D399),
    water: Color(0xFF38BDF8),
    sun: Color(0xFFFBBF24),
    coral: Color(0xFFF87171),
    blobA: Color(0x3334D399),
    blobB: Color(0x2E38BDF8),
    blobC: Color(0x1FFBBF24),
  );

  static FloraPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

abstract final class AppTheme {
  static const _seed = Color(0xFF2E7D32); // leaf green

  static final light = _build(Brightness.light, FloraPalette.light);
  static final dark = _build(Brightness.dark, FloraPalette.dark);

  static ThemeData _build(Brightness brightness, FloraPalette p) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
      primary: p.leaf,
    );
    return ThemeData(colorScheme: scheme, scaffoldBackgroundColor: p.bg);
  }
}
