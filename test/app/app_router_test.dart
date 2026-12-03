import 'package:craft_flutter_template/app/config/app_config_controller.dart';
import 'package:craft_flutter_template/app/router/app_router.dart';
import 'package:craft_flutter_template/core/config/app_env.dart';
import 'package:craft_flutter_template/core/config/app_flavor.dart';
import 'package:craft_flutter_template/core/constants/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  setUp(() => AppFlavor.initialize(AppEnv.development));
  tearDown(AppFlavor.reset);

  testWidgets('every route builds its screen', (WidgetTester tester) async {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);
    final GoRouter router = container.read(goRouterProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    const List<String> paths = <String>[
      '/test',
      '/setup-status',
      '/profile',
      '/paywall', // MODULE(revenuecat)
      '/onboarding', // MODULE(onboarding)
      '/',
    ];
    for (final String path in paths) {
      router.go(path);
      await tester.pump();
      await tester.pump();
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        path,
        reason: path,
      );
    }

    await tester.tap(find.text('Back to start'));
    await tester.pump();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/startup');

    // Let startup's splash delay and any stub latency finish.
    await tester.pump(AppConstants.durationSplash);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the startup hub tiles open their routes', (tester) async {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);
    final GoRouter router = container.read(goRouterProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(AppConstants.durationSplash);
    await tester.pump();

    const Map<String, String> pushed = <String, String>{
      'Profile': '/profile',
      'Paywall': '/paywall', // MODULE(revenuecat)
      'Onboarding': '/onboarding', // MODULE(onboarding)
      'Test services': '/test',
      'Setup status': '/setup-status',
    };
    for (final MapEntry<String, String> tile in pushed.entries) {
      await tester.ensureVisible(find.text(tile.key));
      await tester.tap(find.text(tile.key));
      await tester.pump();
      await tester.pump();
      // Pushed routes sit on top of /startup; the last match is the page.
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        tile.value,
        reason: tile.key,
      );
      router.pop();
      await tester.pump();
      await tester.pump();
    }

    await tester.tap(find.text('Home'));
    await tester.pump();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  group('AppConfigController', () {
    late ProviderContainer container;
    late AppConfigController notifier;

    setUp(() {
      container = ProviderContainer();
      notifier = container.read(appConfigControllerProvider.notifier);
    });
    tearDown(() => container.dispose());

    AppConfigState state() => container.read(appConfigControllerProvider);

    test('starts on the system theme in English', () {
      expect(state().themeMode, ThemeMode.system);
      expect(state().locale, const Locale('en'));
    });

    test('toggles and sets the theme mode', () {
      notifier.toggleTheme();
      expect(state().themeMode, ThemeMode.light);
      notifier.toggleTheme();
      expect(state().themeMode, ThemeMode.dark);
      notifier.setThemeMode(ThemeMode.system);
      expect(state().themeMode, ThemeMode.system);
    });

    test('toggles and sets the locale', () {
      notifier.toggleLocale();
      expect(state().locale, const Locale('es'));
      notifier.toggleLocale();
      expect(state().locale, const Locale('en'));
      notifier.setLocale(const Locale('fr'));
      expect(state().locale, const Locale('fr'));
    });
  });
}
