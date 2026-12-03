import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/home/presentation/home_page.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../startup/app_startup.dart';
import 'app_routes.dart';
import 'not_found_page.dart';

/// The app's single [GoRouter].
///
/// Until [appStartupProvider] has completed, every location redirects to the
/// splash page, carrying the requested location in `?from=`. Once startup is
/// done, the splash page forwards to that location, so deep links and browser
/// refreshes land where the user asked to go.
final routerProvider = Provider<GoRouter>((ref) {
  // Bridges Riverpod to GoRouter: re-runs `redirect` whenever startup changes.
  final startup = ValueNotifier<AsyncValue<void>>(const AsyncLoading());
  ref.listen(
    appStartupProvider,
    (_, next) => startup.value = next,
    fireImmediately: true,
  );

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: startup,
    redirect: (context, state) {
      final ready = startup.value.hasValue;
      final onSplash = state.matchedLocation == AppRoutes.splash;

      if (!ready) {
        if (onSplash) return null;
        final from = state.uri.toString();
        return Uri(
          path: AppRoutes.splash,
          queryParameters: from == AppRoutes.home ? null : {'from': from},
        ).toString();
      }

      if (onSplash) {
        return _safeReturnLocation(state.uri.queryParameters['from']);
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
    ],
    errorBuilder: (context, state) =>
        NotFoundPage(location: state.uri.toString()),
  );

  ref.onDispose(() {
    router.dispose();
    startup.dispose();
  });
  return router;
});

/// Only follow `from` if it is an in-app path, never another origin.
String _safeReturnLocation(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return AppRoutes.home;
  }
  return from;
}
