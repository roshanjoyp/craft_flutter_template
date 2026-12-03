import 'dart:async';

import 'package:craft_flutter_template/core/services/connectivity/connectivity_service.dart';
import 'package:craft_flutter_template/core/services/connectivity/connectivity_service_impl.dart';
import 'package:craft_flutter_template/core/services/log_service/log_service_impl.dart';
import 'package:craft_flutter_template/core/services/permissions/permission_service.dart';
import 'package:craft_flutter_template/core/services/permissions/permission_service_impl.dart';
import 'package:craft_flutter_template/features/test_control_panel/test_control_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../helpers/recording_log_service.dart';

/// Connectivity whose state the test pushes through [states].
class _FakeConnectivity implements ConnectivityService {
  // Closed in the test's tearDown.
  // ignore: close_sinks
  final StreamController<bool> states = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onConnectivityChanged => states.stream;

  @override
  Future<bool> get isConnected async => true;
}

/// Permissions that are always granted, counting requests.
class _FakePermissions implements PermissionService {
  int requests = 0;

  @override
  Future<bool> requestPermission(Permission permission) async {
    requests++;
    return true;
  }

  @override
  Future<bool> checkPermission(Permission permission) async => true;

  @override
  Future<void> openSettings() async {}
}

void main() {
  late RecordingLogService logger;
  late _FakeConnectivity connectivity;
  late _FakePermissions permissions;

  setUp(() {
    logger = RecordingLogService();
    connectivity = _FakeConnectivity();
    permissions = _FakePermissions();
  });
  tearDown(() => connectivity.states.close());

  Future<void> pumpPanel(WidgetTester tester) async {
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (_, _) => const TestScreen()),
        GoRoute(
          path: '/setup-status',
          builder: (_, _) => const Text('setup status route'),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          logServiceProvider.overrideWithValue(logger),
          connectivityServiceProvider.overrideWithValue(connectivity),
          permissionServiceProvider.overrideWithValue(permissions),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pump();
  }

  testWidgets('each service control reaches its service', (tester) async {
    await pumpPanel(tester);

    await tapText(tester, 'Toggle');
    expect(find.text('ThemeMode.light'), findsOneWidget);
    await tapText(tester, 'Toggle (en/es)');
    expect(find.text('es'), findsOneWidget);

    await tapText(tester, 'Info');
    await tapText(tester, 'Warning');
    await tapText(tester, 'Error');
    expect(logger.lines.take(3), <String>[
      'info: Test Info Log',
      'warning: Test Warning Log',
      'error: Test Error Log',
    ]);

    await tester.ensureVisible(find.byIcon(Icons.bug_report));
    await tester.tap(find.byIcon(Icons.bug_report));
    expect(logger.lines.last, contains('Manual Test Crash'));

    expect(find.text('Connected'), findsOneWidget);
    connectivity.states.add(false);
    await tester.pump();
    expect(find.text('Disconnected'), findsOneWidget);

    await tapText(tester, 'Request');
    expect(permissions.requests, 1);
    await tapText(tester, 'Check');
  });

  testWidgets('the setup tile opens the setup status route', (tester) async {
    await pumpPanel(tester);
    await tester.tap(find.text('Setup Status'));
    await tester.pumpAndSettle();
    expect(find.text('setup status route'), findsOneWidget);
  });
}
