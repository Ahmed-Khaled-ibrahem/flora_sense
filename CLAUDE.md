# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

FloraSense is a **web-only** Flutter app. The stack is go_router for navigation, flutter_riverpod 3 for state, and MQTT (HiveMQ Cloud over secure WebSocket, `mqtt_client`) to talk to the ESP32 plant units. `esp32code/flora_unit/` holds the ESP32 firmware (Arduino) and is not part of the Flutter build.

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
```

## Architecture

Code is organised feature-first: `lib/features/<feature>/presentation/` holds pages, and `lib/core/` holds the shared pieces (router, startup, theme).

**Startup → splash → router.** This flow spans several files:
- `core/startup/app_startup.dart`: `appStartupProvider` is a `FutureProvider` that runs all one-time initialisation (currently just a minimum splash time). Riverpod's automatic retry is turned off for it (`retry: … => null`), so failures surface on the splash page with a Retry button that calls `ref.invalidate`.
- `core/router/app_router.dart`: `routerProvider` builds the single `GoRouter`. A `ValueNotifier` mirrors `appStartupProvider` and is passed as `refreshListenable`. Until startup has a value, `redirect` sends every location to `/splash?from=<original>`. Once it has a value, the splash route redirects to `from`, so deep links and browser refreshes survive. `from` is only followed if it is an in-app path.
- `features/splash/presentation/splash_page.dart` only *displays* the startup state. It never navigates; the redirect does.
- Add new routes to `AppRoutes` (path constants) and to the `routes:` list. Unknown paths go to `NotFoundPage` via `errorBuilder`. Add future auth gating in the same `redirect`.

**URLs:** `main.dart` calls `usePathUrlStrategy()` (clean URLs, no `#`), so the host has to rewrite all paths to `index.html` (a single-page-app fallback on the host).

**MQTT:** settings live in `core/config/mqtt_config.dart` (overridable with `--dart-define`). `features/units/data/plant_bus.dart` is the interface; `plant_bus_web.dart` is the real client, picked by a conditional import, and `plant_bus_stub.dart` is used in tests. `UnitsController` (`unitsProvider`) turns `florasense/units/<id>/state|online` messages into `PlantUnit`s and publishes commands to `.../<id>/cmd`. The topic layout and JSON keys must match `esp32code/flora_unit/flora_unit.ino`.

**i18n / theme:** text comes from `core/i18n/strings.dart` (`context.s`), with English and Arabic in one class; RTL is set by a `Directionality` in `MaterialApp.builder`, not by Material localization delegates. Theme mode and language are kept in `settingsProvider` (shared_preferences). Colours come from `FloraPalette.of(context)`.

**Tests** override `appStartupProvider` and `plantBusProvider` (with `FakeBus`) in a `ProviderContainer` and mount the app with `UncontrolledProviderScope` (see `pumpApp` in `test/widget_test.dart`). The dashboard has looping animations, so never use `pumpAndSettle()`; use the `settle` helper, and end each test with `finish` so timers are cancelled.

## Conventions

- **Material import:** widgets come from `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.
- **Dart SDK `^3.14`:** the code uses dot-shorthand syntax (`.fromSeed(...)`, `mainAxisSize: .min`). This is intentional, so don't expand it.
- Riverpod providers are written by hand (no `riverpod_generator`/build_runner).
- **Animation performance (web):** wrap every looping animation in a `RepaintBoundary` so it doesn't repaint its parent each frame. Avoid `MaskFilter.blur` in painters that redraw every frame; use `paintGlow`/`paintSoftShadow` (`units/presentation/machines/machine_motion.dart`) instead. Open full-screen dialogs through `CoveringDialogs.track` so the home page pauses its animations underneath (`PauseWhenCovered`). Watch `clockProvider` only in the smallest widget that shows time, or through `.select`.
