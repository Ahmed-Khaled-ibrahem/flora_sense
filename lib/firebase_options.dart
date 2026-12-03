// PLACEHOLDER — replace by running, from the project root:
//
//   flutterfire configure --platforms=web
//
// That command overwrites this file with your Firebase project's web config.
// Until then the splash page shows the error below with a Retry button.

import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw UnsupportedError(
      'Firebase is not configured yet. Run `flutterfire configure --platforms=web`.',
    );
  }
}
