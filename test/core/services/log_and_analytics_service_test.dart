import 'package:craft_flutter_template/core/config/app_env.dart';
import 'package:craft_flutter_template/core/config/app_flavor.dart';
import 'package:craft_flutter_template/core/services/analytics_service/analytics_service.dart';
import 'package:craft_flutter_template/core/services/analytics_service/analytics_service_impl.dart';
import 'package:craft_flutter_template/core/services/crash_service/crash_service.dart';
import 'package:craft_flutter_template/core/services/crash_service/crash_service_impl.dart';
import 'package:craft_flutter_template/core/services/log_service/log_service.dart';
import 'package:craft_flutter_template/core/services/log_service/log_service_impl.dart';
import 'package:craft_flutter_template/core/services/update_service/update_service.dart';
import 'package:craft_flutter_template/core/services/update_service/update_service_impl.dart';
import 'package:craft_flutter_template/core/utils/result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';

import '../../helpers/recording_log_service.dart';

/// A [LogOutput] that keeps printed lines instead of writing to the console.
class _MemoryOutput extends LogOutput {
  final List<OutputEvent> events = <OutputEvent>[];

  @override
  void output(OutputEvent event) => events.add(event);
}

void main() {
  tearDown(AppFlavor.reset);

  group('LoggerLogService', () {
    for (final AppEnv env in AppEnv.values) {
      test('builds a logger for ${env.name} and never throws', () {
        AppFlavor.initialize(env);
        final LoggerLogService service = LoggerLogService();
        final Object error = StateError('x');
        service
          ..debug('d')
          ..info('i')
          ..warning('w', error, StackTrace.current)
          ..error('e', error, StackTrace.current)
          ..wtf('f', error, StackTrace.current);
      });
    }

    test('silences debug, info and warning in production', () {
      AppFlavor.initialize(AppEnv.production);
      final _MemoryOutput out = _MemoryOutput();
      final LoggerLogService service = LoggerLogService(
        Logger(level: Level.trace, output: out, printer: SimplePrinter()),
      );
      service
        ..debug('d')
        ..info('i')
        ..warning('w')
        ..error('e')
        ..wtf('f');
      expect(out.events.map((OutputEvent e) => e.level), <Level>[
        Level.error,
        Level.fatal,
      ]);
    });

    test('passes every level through outside production', () {
      AppFlavor.initialize(AppEnv.development);
      final _MemoryOutput out = _MemoryOutput();
      final LoggerLogService service = LoggerLogService(
        Logger(level: Level.trace, output: out, printer: SimplePrinter()),
      );
      service
        ..debug('d')
        ..info('i')
        ..warning('w')
        ..error('e')
        ..wtf('f');
      expect(out.events, hasLength(5));
    });
  });

  group('DebugAnalyticsService failures', () {
    late RecordingLogService logger;
    late DebugAnalyticsService service;

    setUp(() {
      logger = RecordingLogService()..throwOn.add('debug');
      service = DebugAnalyticsService(logger);
    });

    test('logEvent throws AppException and logs the failure', () async {
      await expectLater(service.logEvent('tap'), throwsA(isA<AppException>()));
      expect(logger.lines.single, startsWith('error:'));
    });

    test('logScreenView throws AppException', () async {
      await expectLater(
        service.logScreenView('home'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            'analytics/log-screen-failed',
          ),
        ),
      );
    });

    test('setUserProperty throws AppException', () async {
      await expectLater(
        service.setUserProperty('tier', 'gold'),
        throwsA(isA<AppException>()),
      );
    });
  });

  group('UpdateService', () {
    test('the stub reports no update', () async {
      final CustomUpdateService service = CustomUpdateService(
        logger: RecordingLogService(),
      );
      expect(await service.checkForUpdate(), isNull);
    });

    test('AppUpdateInfo carries its details', () {
      // Non-const on purpose: exercises the constructor at runtime.
      // ignore: prefer_const_constructors
      final AppUpdateInfo info = AppUpdateInfo(
        version: '2.1.0',
        isMandatory: true,
        releaseNotesUrl: 'https://example.com/notes',
      );
      expect(info.version, '2.1.0');
      expect(info.isMandatory, isTrue);
      expect(info.releaseNotesUrl, 'https://example.com/notes');
    });
  });

  test('providers build the default implementations', () {
    AppFlavor.initialize(AppEnv.development);
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(logServiceProvider), isA<LogService>());
    expect(container.read(analyticsServiceProvider), isA<AnalyticsService>());
    expect(container.read(crashServiceProvider), isA<CrashService>());
    expect(container.read(updateServiceProvider), isA<UpdateService>());
  });
}
