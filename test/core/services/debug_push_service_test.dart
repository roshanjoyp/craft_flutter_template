import 'package:craft_flutter_template/core/services/push_service/push_service.dart';
import 'package:craft_flutter_template/core/services/push_service/push_service_impl.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/recording_log_service.dart';

void main() {
  late RecordingLogService logger;

  setUp(() => logger = RecordingLogService());

  group('PushMessage', () {
    test('route reads the "route" data key when it is a string', () {
      const PushMessage withRoute = PushMessage(
        data: <String, Object?>{'route': '/profile'},
      );
      const PushMessage withoutRoute = PushMessage(
        data: <String, Object?>{'other': 1},
      );
      const PushMessage nonString = PushMessage(
        data: <String, Object?>{'route': 42},
      );

      expect(withRoute.route, '/profile');
      expect(withoutRoute.route, isNull);
      expect(nonString.route, isNull);
    });
  });

  group('DebugPushService', () {
    test('grants permission, serves the debug token, accepts topics', () async {
      final DebugPushService service = DebugPushService(logger);

      expect(await service.requestPermission(), isTrue);
      final token = await service.getToken();
      expect(token.getOrNull(), DebugPushService.debugToken);
      expect((await service.subscribeToTopic('news')).isSuccess, isTrue);
      expect((await service.unsubscribeFromTopic('news')).isSuccess, isTrue);
      expect(await service.getInitialMessage(), isNull);
      expect(logger.lines, isNotEmpty);

      service.dispose();
    });

    test('simulated messages reach the corresponding streams', () async {
      final DebugPushService service = DebugPushService(logger);
      final List<PushMessage> foreground = <PushMessage>[];
      final List<PushMessage> opened = <PushMessage>[];
      service.onForegroundMessage.listen(foreground.add);
      service.onMessageOpened.listen(opened.add);

      service.simulateForegroundMessage(const PushMessage(title: 'hi'));
      service.simulateMessageOpened(
        const PushMessage(data: <String, Object?>{'route': '/profile'}),
      );
      await Future<void>.delayed(Duration.zero);

      expect(foreground.single.title, 'hi');
      expect(opened.single.route, '/profile');

      service.dispose();
    });
  });

  test('the stub exposes a token refresh stream', () {
    final DebugPushService service = DebugPushService(logger);
    expect(service.onTokenRefresh, isA<Stream<String>>());
    service.dispose();
  });
}
