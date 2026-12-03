import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The app version from `pubspec.yaml` (`version: 1.2.3+4`), formatted as
/// `1.2.3 (4)`. On the web Flutter writes it to `version.json` at build/run
/// time, and package_info_plus reads it from there, so bumping the version in
/// pubspec.yaml is all that's needed.
final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  final build = info.buildNumber;
  return build.isEmpty ? info.version : '${info.version} ($build)';
});
