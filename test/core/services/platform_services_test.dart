import 'dart:async';

import 'package:craft_flutter_template/core/config/app_env.dart';
import 'package:craft_flutter_template/core/config/app_flavor.dart';
import 'package:craft_flutter_template/core/services/connectivity/connectivity_service.dart';
import 'package:craft_flutter_template/core/services/connectivity/connectivity_service_impl.dart';
import 'package:craft_flutter_template/core/services/permissions/permission_service.dart';
import 'package:craft_flutter_template/core/services/permissions/permission_service_impl.dart';
import 'package:craft_flutter_template/core/utils/result.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../helpers/recording_log_service.dart';

class _MockInternetConnection extends Mock implements InternetConnection {}

/// The channel `permission_handler` talks to on every platform.
const MethodChannel _permissions = MethodChannel(
  'flutter.baseflow.com/permissions/methods',
);

/// Answers permission calls with [status] (0 denied, 1 granted), or throws a
/// [PlatformException] when [fail] is set.
void _fakePermissions({int status = 1, bool fail = false}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_permissions, (MethodCall call) async {
        if (fail) throw PlatformException(code: 'boom');
        return switch (call.method) {
          'requestPermissions' => <int, int>{
            for (final int p in (call.arguments as List<Object?>).cast<int>())
              p: status,
          },
          'checkPermissionStatus' => status,
          'openAppSettings' => true,
          _ => null,
        };
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late RecordingLogService logger;

  setUp(() => logger = RecordingLogService());
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_permissions, null);
    AppFlavor.reset();
  });

  group('RealConnectivityService', () {
    late _MockInternetConnection connection;
    late RealConnectivityService service;

    setUp(() {
      connection = _MockInternetConnection();
      service = RealConnectivityService(
        internetConnection: connection,
        logger: logger,
      );
    });

    test('isConnected reports the checker result', () async {
      when(() => connection.hasInternetAccess).thenAnswer((_) async => true);
      expect(await service.isConnected, isTrue);
    });

    test('isConnected wraps failures in AppException', () async {
      when(() => connection.hasInternetAccess).thenThrow(StateError('x'));
      await expectLater(service.isConnected, throwsA(isA<AppException>()));
      expect(logger.lines.single, startsWith('error:'));
    });

    test('onConnectivityChanged maps statuses and wraps errors', () async {
      final StreamController<InternetStatus> statuses =
          StreamController<InternetStatus>();
      when(() => connection.onStatusChange).thenAnswer((_) => statuses.stream);

      final List<Object> seen = <Object>[];
      final Completer<void> done = Completer<void>();
      service.onConnectivityChanged.listen(
        seen.add,
        onError: seen.add,
        onDone: done.complete,
      );
      statuses
        ..add(InternetStatus.connected)
        ..add(InternetStatus.disconnected)
        ..addError(StateError('x'));
      await statuses.close();
      await done.future;

      expect(seen.take(2), <bool>[true, false]);
      expect(seen.last, isA<AppException>());
    });
  });

  group('RealPermissionService', () {
    late RealPermissionService service;

    setUp(() => service = RealPermissionService(logger: logger));

    test('reports granted and denied permissions', () async {
      _fakePermissions();
      expect(await service.requestPermission(Permission.camera), isTrue);
      expect(await service.checkPermission(Permission.camera), isTrue);
      await service.openSettings();

      _fakePermissions(status: 0);
      expect(await service.requestPermission(Permission.camera), isFalse);
      expect(await service.checkPermission(Permission.camera), isFalse);
    });

    test('wraps platform failures in AppException', () async {
      _fakePermissions(fail: true);
      final Matcher fails = throwsA(isA<AppException>());
      await expectLater(service.requestPermission(Permission.camera), fails);
      await expectLater(service.checkPermission(Permission.camera), fails);
      await expectLater(service.openSettings(), fails);
      expect(logger.lines, hasLength(3));
    });
  });

  test('providers build the real implementations', () {
    AppFlavor.initialize(AppEnv.development);
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(connectivityServiceProvider),
      isA<ConnectivityService>(),
    );
    expect(container.read(permissionServiceProvider), isA<PermissionService>());
  });
}
