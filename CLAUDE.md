# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

FloraSense is a **web-only** Flutter app. The stack is go_router for navigation, flutter_riverpod 3 for state, and Firebase (only `firebase_core` so far). The empty `esp32code/` directory is reserved for ESP32 sensor firmware and is not part of the Flutter build.

## Commands

```sh
flutter pub get
flutter run -d chrome
flutter analyze
flutter test                                   # all tests
flutter test test/widget_test.dart             # one file
flutter test --plain-name "shows a retry when startup fails"   # one test
dart format lib test
flutter build web                              # output in build/web
flutterfire configure --platforms=web          # (re)generates lib/firebase_options.dart
```

`flutterfire` is installed as a Dart global (`~/.pub-cache/bin`), which may not be on PATH. If it isn't, use `dart pub global run flutterfire_cli:flutterfire`.

## Architecture

Code is organised feature-first: `lib/features/<feature>/presentation/` holds pages, and `lib/core/` holds the shared pieces (router, startup, theme).

**Startup → splash → router.** This flow spans several files:
- `core/startup/app_startup.dart`: `appStartupProvider` is a `FutureProvider` that runs all one-time initialisation (Firebase, plus a minimum splash time). Riverpod's automatic retry is turned off for it (`retry: … => null`), so failures surface on the splash page with a Retry button that calls `ref.invalidate`.
- `core/router/app_router.dart`: `routerProvider` builds the single `GoRouter`. A `ValueNotifier` mirrors `appStartupProvider` and is passed as `refreshListenable`. Until startup has a value, `redirect` sends every location to `/splash?from=<original>`. Once it has a value, the splash route redirects to `from`, so deep links and browser refreshes survive. `from` is only followed if it is an in-app path.
- `features/splash/presentation/splash_page.dart` only *displays* the startup state. It never navigates; the redirect does.
- Add new routes to `AppRoutes` (path constants) and to the `routes:` list. Unknown paths go to `NotFoundPage` via `errorBuilder`. Add future auth gating in the same `redirect`.

**URLs:** `main.dart` calls `usePathUrlStrategy()` (clean URLs, no `#`), so the host has to rewrite all paths to `index.html` (on Firebase Hosting, a `rewrites` entry).

**Firebase config:** `lib/firebase_options.dart` is a placeholder that throws until `flutterfire configure` overwrites it. While it throws, the app stays on the splash error state.

**Tests** never touch Firebase. They override `appStartupProvider` in a `ProviderContainer` and mount the app with `UncontrolledProviderScope` (see `pumpApp` in `test/widget_test.dart`). While the splash spinner is visible, use `pump()`, not `pumpAndSettle()`, because the spinner never settles.

## Conventions

- **Material import:** widgets come from `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.
- **Dart SDK `^3.14`:** the code uses dot-shorthand syntax (`.fromSeed(...)`, `mainAxisSize: .min`). This is intentional, so don't expand it.
- Riverpod providers are written by hand (no `riverpod_generator`/build_runner).
