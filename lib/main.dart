import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  // Clean URLs (/plants/1) instead of hash URLs (/#/plants/1). The host must
  // rewrite unknown paths to index.html (Firebase Hosting: "rewrites").
  usePathUrlStrategy();
  runApp(const ProviderScope(child: FloraSenseApp()));
}
