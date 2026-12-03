import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/startup/app_startup.dart';
import '../../home/presentation/flora_logo.dart';

/// Shown while [appStartupProvider] runs. Navigation away from here is done by
/// the router's redirect, not by this widget.
class SplashPage extends ConsumerWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startup = ref.watch(appStartupProvider);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: .min,
              children: [
                const FloraLogo(size: 120),
                const SizedBox(height: 16),
                Text('FloraSense', style: textTheme.headlineMedium),
                const SizedBox(height: 32),
                if (startup.hasError) ...[
                  Text(
                    'Something went wrong while starting the app.',
                    textAlign: .center,
                    style: textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${startup.error}',
                    textAlign: .center,
                    style: textTheme.bodySmall?.copyWith(color: colors.error),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ref.invalidate(appStartupProvider),
                    child: const Text('Retry'),
                  ),
                ] else
                  const CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
