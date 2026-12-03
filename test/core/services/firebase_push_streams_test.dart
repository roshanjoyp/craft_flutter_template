import 'dart:async';

import 'package:craft_flutter_template/core/services/permissions/permission_service.dart';
import 'package:craft_flutter_template/core/services/push_service/firebase_push_service_impl.dart';
import 'package:craft_flutter_template/core/services/push_service/push_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/recording_log_service.dart';

class _MockMessaging extends Mock implements FirebaseMessaging {}

class _MockPermissions extends Mock implements PermissionService {}

void main() {
  late _MockMessaging messaging;
  late RecordingLogService logger;
  late FirebasePushServiceImpl service;

  setUp(() {
    messaging = _MockMessaging();
    logger = RecordingLogService();
    service = FirebasePushServiceImpl(
      _MockPermissions(),
      logger,
      messaging: messaging,
    );
  });

  test('the background handler accepts a message', () async {
    await firebaseMessagingBackgroundHandler(
      const RemoteMessage(messageId: 'm1'),
    );
  });

  test('token refreshes come from FCM', () async {
    when(
      () => messaging.onTokenRefresh,
    ).thenAnswer((_) => Stream<String>.value('t2'));
    expect(await service.onTokenRefresh.first, 't2');
  });

  test('message streams are exposed as PushMessage streams', () {
    expect(service.onForegroundMessage, isA<Stream<PushMessage>>());
    expect(service.onMessageOpened, isA<Stream<PushMessage>>());
  });

  test('unsubscribeFromTopic succeeds, or maps the failure', () async {
    when(() => messaging.unsubscribeFromTopic('news')).thenAnswer((_) async {});
    expect((await service.unsubscribeFromTopic('news')).isSuccess, isTrue);

    when(
      () => messaging.unsubscribeFromTopic('news'),
    ).thenThrow(StateError('offline'));
    final bool failed = (await service.unsubscribeFromTopic('news')).isFailure;
    expect(failed, isTrue);
    expect(logger.lines.single, startsWith('error:'));
  });
}
