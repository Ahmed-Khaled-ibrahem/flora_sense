import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../firebase_options.dart';

/// Shortest time the splash screen stays up, so it doesn't just flash by.
const minSplashDuration = Duration(milliseconds: 1200);

/// Everything the app needs before it can show real pages.
///
/// The router keeps the user on the splash page until this completes, and the
/// splash page shows its error (with a retry) if it fails. Add more one-time
/// initialisation here (remote config, cached session, …).
final appStartupProvider = FutureProvider<void>(
  (ref) async {
    await Future.wait([
      Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
      Future<void>.delayed(minSplashDuration),
    ]);
  },
  // Startup failures are shown to the user with a retry button instead of
  // Riverpod's automatic background retries.
  retry: (retryCount, error) => null,
);
