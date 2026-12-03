import 'package:craft_flutter_template/core/config/app_env.dart';
import 'package:craft_flutter_template/core/config/app_flavor.dart';
import 'package:craft_flutter_template/core/config/network/network_config.dart';
import 'package:craft_flutter_template/core/services/network_service/dio_network_service_impl.dart';
import 'package:craft_flutter_template/core/services/network_service/network_service.dart';
import 'package:craft_flutter_template/core/services/network_service/network_service_impl.dart';
import 'package:craft_flutter_template/core/utils/result.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/recording_log_service.dart';

void main() {
  late RecordingLogService logger;

  setUp(() => logger = RecordingLogService());
  tearDown(AppFlavor.reset);

  test('NetworkConfig resolves one base URL per flavor', () {
    final Set<String> urls = <String>{};
    for (final AppEnv env in AppEnv.values) {
      AppFlavor.reset();
      AppFlavor.initialize(env);
      urls.add(NetworkConfig.baseUrl);
    }
    expect(urls, hasLength(AppEnv.values.length));
    expect(NetworkConfig.baseUrl, 'https://api.example.com');
  });

  test('DebugNetworkService answers every verb with an empty 200', () async {
    final DebugNetworkService service = DebugNetworkService(logger);
    final List<Result<NetworkResponse>> results = <Result<NetworkResponse>>[
      await service.post('/a'),
      await service.put('/a'),
      await service.patch('/a'),
      await service.delete('/a'),
    ];
    expect(results.every((Result<NetworkResponse> r) => r.isSuccess), isTrue);
    expect(logger.lines, hasLength(4));
  });

  group('DioNetworkService', () {
    test('fromConfig builds a service for the active flavor', () {
      AppFlavor.initialize(AppEnv.staging);
      // Construction only: the configured Dio is private, and sending a
      // real request would hit the placeholder host.
      expect(DioNetworkService.fromConfig(logger), isA<NetworkService>());
    });

    test('sends PUT and PATCH with their bodies', () async {
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (RequestOptions o) async => jsonBody(<String, String>{}, 200),
      );
      final Dio dio = Dio(BaseOptions(baseUrl: 'https://test.example.com'))
        ..httpClientAdapter = adapter;
      final DioNetworkService service = DioNetworkService(dio, logger);

      await service.put('/v1/x', body: <String, int>{'a': 1});
      expect(adapter.lastOptions!.method, 'PUT');
      await service.patch('/v1/x', body: <String, int>{'a': 2});
      expect(adapter.lastOptions!.method, 'PATCH');
      expect(adapter.lastOptions!.data, <String, int>{'a': 2});
    });

    test('maps a non-Dio failure to network/unknown', () async {
      final DioNetworkService service = DioNetworkService(
        Dio(),
        logger,
        tokenProvider: () async => throw StateError('no token'),
      );

      final Result<NetworkResponse> result = await service.get('/v1/x');

      result.fold(
        onSuccess: (_) => fail('expected failure'),
        onFailure: (AppException e) => expect(e.code, 'network/unknown'),
      );
      expect(logger.lines.single, startsWith('error:'));
    });
  });

  test('the provider binds the stub by default', () {
    AppFlavor.initialize(AppEnv.development);
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(networkServiceProvider), isA<DebugNetworkService>());
  });
}
