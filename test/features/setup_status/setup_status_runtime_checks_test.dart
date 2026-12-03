import 'package:craft_flutter_template/core/config/app_env.dart';
import 'package:craft_flutter_template/core/config/app_flavor.dart';
import 'package:craft_flutter_template/core/services/log_service/log_service_impl.dart'; // MODULE(push)
import 'package:craft_flutter_template/core/services/push_service/push_service_impl.dart'; // MODULE(push)
import 'package:craft_flutter_template/core/utils/result.dart';
import 'package:craft_flutter_template/features/auth/data/auth_repository_impl.dart';
import 'package:craft_flutter_template/features/auth/domain/user_entity.dart';
import 'package:craft_flutter_template/features/setup_status/domain/runtime_check_entity.dart';
import 'package:craft_flutter_template/features/setup_status/presentation/setup_status_controller.dart';
import 'package:craft_flutter_template/features/setup_status/presentation/setup_status_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart' show Override;

/// The controller with every module treated as enabled, so the runtime
/// checks run even though the template ships with the modules off.
class _AllEnabledController extends SetupStatusController {
  @override
  Map<String, RuntimeCheckEntity> build() => <String, RuntimeCheckEntity>{
    for (final String id in super.build().keys)
      id: RuntimeCheckEntity(stepId: id, status: RuntimeCheckStatus.notRun),
  };
}

/// Stub auth whose anonymous sign-in fails.
class _FailingAuth extends StubAuthRepository {
  @override
  Future<Result<UserEntity>> signInAnonymously() async =>
      const Failure<UserEntity>(AppException(message: 'auth is off'));
}

// MODULE(push): begin
/// Stub push whose token request returns [result].
class _TokenPush extends DebugPushService {
  _TokenPush(super.logger, this.result);

  final Result<String?> result;

  @override
  Future<Result<String?>> getToken() async => result;
}
// MODULE(push): end

void main() {
  setUp(() => AppFlavor.initialize(AppEnv.development));
  tearDown(AppFlavor.reset);

  ProviderContainer containerWith(List<Override> overrides) {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        setupStatusControllerProvider.overrideWith(_AllEnabledController.new),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    // Keep the auto-dispose controller alive across async checks, the way
    // the Setup Status screen's watch does.
    container.listen(setupStatusControllerProvider, (_, _) {});
    return container;
  }

  RuntimeCheckEntity check(ProviderContainer c, String id) =>
      c.read(setupStatusControllerProvider)[id]!;

  test('runAll runs every check with the default stubs', () async {
    final ProviderContainer c = containerWith(<Override>[]);
    await c.read(setupStatusControllerProvider.notifier).runAll();

    // No Firebase app is initialized in unit tests.
    expect(check(c, 'firebase.initializes').status, RuntimeCheckStatus.failed);
    expect(check(c, 'firebase.anon_auth').status, RuntimeCheckStatus.passed);
    // MODULE(push): begin
    expect(check(c, 'push.fcm_token').status, RuntimeCheckStatus.passed);
    expect(check(c, 'push.fcm_token').detail, startsWith('Token: '));
    // MODULE(push): end
  });

  test('a failed anonymous sign-in fails its check', () async {
    final ProviderContainer c = containerWith(<Override>[
      authRepositoryProvider.overrideWithValue(_FailingAuth()),
    ]);
    await c
        .read(setupStatusControllerProvider.notifier)
        .run('firebase.anon_auth');
    expect(check(c, 'firebase.anon_auth').detail, 'auth is off');
  });

  // MODULE(push): begin
  test('a missing or failed FCM token fails its check', () async {
    for (final Result<String?> result in <Result<String?>>[
      const Success<String?>(null),
      const Failure<String?>(AppException(message: 'no APNs key')),
    ]) {
      final ProviderContainer c = containerWith(<Override>[
        pushServiceProvider.overrideWith(
          (Ref ref) => _TokenPush(ref.watch(logServiceProvider), result),
        ),
      ]);
      await c
          .read(setupStatusControllerProvider.notifier)
          .run('push.fcm_token');
      expect(check(c, 'push.fcm_token').status, RuntimeCheckStatus.failed);
    }
  });
  // MODULE(push): end

  testWidgets('tapping Run on a check runs it', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          setupStatusControllerProvider.overrideWith(_AllEnabledController.new),
        ],
        child: const MaterialApp(home: SetupStatusScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Run').first);
    await tester.pump();
    await tester.pump();
    expect(
      find.text('No Firebase app initialized at startup.'),
      findsOneWidget,
    );
  });
}
