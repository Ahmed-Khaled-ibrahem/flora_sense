import 'dart:async';

import 'package:flora_sense/app.dart';
import 'package:flora_sense/core/router/app_router.dart';
import 'package:flora_sense/core/startup/app_startup.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Pumps the app with startup replaced by [startup], so tests never touch
/// Firebase.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  required Future<void> Function() startup,
}) async {
  final container = ProviderContainer(
    overrides: [appStartupProvider.overrideWith((ref) => startup())],
    retry: (retryCount, error) => null,
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const FloraSenseApp(),
    ),
  );
  return container;
}

void main() {
  testWidgets('shows splash until startup completes, then home', (
    tester,
  ) async {
    final done = Completer<void>();
    await pumpApp(tester, startup: () => done.future);
    await tester.pump();

    expect(find.text('FloraSense'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    done.complete();
    await tester.pumpAndSettle();

    expect(find.text('Welcome to FloraSense'), findsOneWidget);
  });

  testWidgets('returns to the deep-linked location after splash', (
    tester,
  ) async {
    final done = Completer<void>();
    final container = await pumpApp(tester, startup: () => done.future);
    container.read(routerProvider).go('/does-not-exist');
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    done.complete();
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsOneWidget);
    expect(find.text('/does-not-exist'), findsOneWidget);
  });

  testWidgets('shows a retry when startup fails', (tester) async {
    var attempts = 0;
    await pumpApp(
      tester,
      startup: () async {
        attempts++;
        if (attempts == 1) throw StateError('boom');
      },
    );
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Welcome to FloraSense'), findsOneWidget);
  });
}
