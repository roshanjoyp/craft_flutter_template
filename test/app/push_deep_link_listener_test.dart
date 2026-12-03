import 'package:craft_flutter_template/app/config/push_deep_link_listener.dart';
import 'package:craft_flutter_template/app/router/app_router.dart';
import 'package:craft_flutter_template/core/config/app_env.dart';
import 'package:craft_flutter_template/core/config/app_flavor.dart';
import 'package:craft_flutter_template/core/services/log_service/log_service_impl.dart';
import 'package:craft_flutter_template/core/services/push_service/push_service.dart';
import 'package:craft_flutter_template/core/services/push_service/push_service_impl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

/// Mocktail mock of the app router.
class MockGoRouter extends Mock implements GoRouter {}

/// A stub push service whose app was launched from a notification tap.
class _LaunchedFromTapPushService extends DebugPushService {
  _LaunchedFromTapPushService(super.logger);

  @override
  Future<PushMessage?> getInitialMessage() async =>
      const PushMessage(data: <String, Object?>{'route': '/paywall'});
}

void main() {
  late MockGoRouter router;
  late ProviderContainer container;

  setUp(() {
    // LoggerLogService reads the active flavor on construction.
    AppFlavor.initialize(AppEnv.development);
    router = MockGoRouter();
    container = ProviderContainer(
      overrides: [goRouterProvider.overrideWith((ref) => router)],
    );
    // Activate the listener the way the App widget does (a watch);
    // a bare read could leave the provider paused in Riverpod 3.
    container.listen(pushDeepLinkListenerProvider, (_, _) {});
  });

  tearDown(() {
    container.dispose();
    AppFlavor.reset();
  });

  DebugPushService pushService() =>
      container.read(pushServiceProvider) as DebugPushService;

  group('pushDeepLinkListener', () {
    test('navigates to the route of a tapped notification', () async {
      when(() => router.go(any())).thenReturn(null);

      pushService().simulateMessageOpened(
        const PushMessage(data: <String, Object?>{'route': '/profile'}),
      );
      await Future<void>.delayed(Duration.zero);

      verify(() => router.go('/profile')).called(1);
    });

    test('ignores tapped notifications without a route', () async {
      pushService().simulateMessageOpened(
        const PushMessage(title: 'No route here'),
      );
      await Future<void>.delayed(Duration.zero);

      verifyNever(() => router.go(any()));
    });

    test('foreground messages do not navigate', () async {
      pushService().simulateForegroundMessage(
        const PushMessage(data: <String, Object?>{'route': '/profile'}),
      );
      await Future<void>.delayed(Duration.zero);

      verifyNever(() => router.go(any()));
    });
  });

  test('opens the route of the notification that launched the app', () async {
    final MockGoRouter launchRouter = MockGoRouter();
    when(() => launchRouter.go(any())).thenReturn(null);
    final ProviderContainer launched = ProviderContainer(
      overrides: [
        goRouterProvider.overrideWith((ref) => launchRouter),
        pushServiceProvider.overrideWith(
          (ref) => _LaunchedFromTapPushService(ref.watch(logServiceProvider)),
        ),
      ],
    );
    addTearDown(launched.dispose);
    launched.listen(pushDeepLinkListenerProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);

    verify(() => launchRouter.go('/paywall')).called(1);
  });

  test('the stub exposes a token refresh stream', () {
    expect(pushService().onTokenRefresh, isA<Stream<String>>());
  });
}
