import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/i18n/strings.dart';
import 'core/router/app_router.dart';
import 'core/settings/settings_controller.dart';
import 'core/theme/app_theme.dart';

class FloraSenseApp extends ConsumerWidget {
  const FloraSenseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'FloraSense',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      themeAnimationDuration: const Duration(milliseconds: 450),
      routerConfig: ref.watch(routerProvider),
      // Arabic/English is handled by our own strings + text direction, so the
      // app does not depend on Material's localization delegates.
      builder: (context, child) => L10n(
        strings: S(settings.arabic),
        child: Directionality(
          textDirection: settings.arabic
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
