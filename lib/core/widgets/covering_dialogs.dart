import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// How many full dialogs currently cover the home page. While it is above
/// zero, the home page pauses its own looping animations (see
/// [PauseWhenCovered]): they're hidden behind the dialog anyway, and running
/// them steals frame time from the dialog.
final coveringDialogsProvider = NotifierProvider<CoveringDialogs, int>(
  CoveringDialogs.new,
);

class CoveringDialogs extends Notifier<int> {
  @override
  int build() => 0;

  void _opened() => state++;
  void _closed() => state--;

  /// Counts the dialog as open until [show] completes.
  static Future<T?> track<T>(
    BuildContext context,
    Future<T?> Function() show,
  ) async {
    final notifier = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(coveringDialogsProvider.notifier);
    notifier._opened();
    try {
      return await show();
    } finally {
      notifier._closed();
    }
  }
}

/// Freezes every animation below it while a dialog covers the page.
class PauseWhenCovered extends ConsumerWidget {
  const PauseWhenCovered({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final covered = ref.watch(coveringDialogsProvider) > 0;
    return TickerMode(enabled: !covered, child: child);
  }
}
