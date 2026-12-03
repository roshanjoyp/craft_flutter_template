import 'package:craft_flutter_template/core/services/network_service/dio_network_error_mapper.dart';
import 'package:craft_flutter_template/core/services/network_service/dio_network_service_impl.dart';
import 'package:craft_flutter_template/core/services/network_service/network_service.dart';
import 'package:craft_flutter_template/core/services/network_service/network_service_impl.dart';
import 'package:craft_flutter_template/core/utils/result.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/recording_log_service.dart';

void main() {
  late RecordingLogService logger;

  setUp(() => logger = RecordingLogService());

  group('DebugNetworkService', () {
    test('returns an empty 200 success and logs the request', () async {
      final DebugNetworkService service = DebugNetworkService(logger);

      final Result<NetworkResponse> result = await service.get('/v1/thing');

      expect(result.isSuccess, isTrue);
      final NetworkResponse response = result.getOrNull()!;
      expect(response.statusCode, 200);
      expect(response.data, <String, dynamic>{});
      expect(logger.lines.single, contains('GET /v1/thing'));
    });
  });

  group('DioNetworkService', () {
    Dio dioWith(FakeHttpAdapter adapter) {
      final Dio dio = Dio(BaseOptions(baseUrl: 'https://test.example.com'));
      dio.httpClientAdapter = adapter;
      return dio;
    }

    test('decodes a JSON success response', () async {
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (RequestOptions o) async => jsonBody(<String, String>{'id': '7'}, 200),
      );
      final DioNetworkService service = DioNetworkService(
        dioWith(adapter),
        logger,
      );

      final Result<NetworkResponse> result = await service.get(
        '/v1/profile',
        queryParameters: <String, dynamic>{'full': true},
      );

      final NetworkResponse response = result.getOrNull()!;
      expect(response.statusCode, 200);
      expect(response.data, <String, String>{'id': '7'});
      expect(adapter.lastOptions!.method, 'GET');
      expect(adapter.lastOptions!.uri.queryParameters, {'full': 'true'});
    });

    test('attaches the bearer token from the token provider', () async {
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (RequestOptions o) async => jsonBody(<String, String>{}, 200),
      );
      final DioNetworkService service = DioNetworkService(
        dioWith(adapter),
        logger,
        tokenProvider: () async => 'token-123',
      );

      await service.post('/v1/items', body: <String, String>{'name': 'x'});

      expect(adapter.lastOptions!.headers['Authorization'], 'Bearer token-123');
      expect(adapter.lastOptions!.method, 'POST');
      expect(adapter.lastOptions!.data, <String, String>{'name': 'x'});
    });

    test('maps a non-2xx response to a network/http-<status> failure '
        'and logs it', () async {
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (RequestOptions o) async =>
            jsonBody(<String, String>{'error': 'gone'}, 404),
      );
      final DioNetworkService service = DioNetworkService(
        dioWith(adapter),
        logger,
      );

      final Result<NetworkResponse> result = await service.delete('/v1/x');

      expect(result.isFailure, isTrue);
      result.fold(
        onSuccess: (_) => fail('expected failure'),
        onFailure: (AppException e) {
          expect(e.code, 'network/http-404');
          expect(e.message, contains('DELETE /v1/x'));
        },
      );
      expect(logger.lines.single, startsWith('error:'));
    });
  });

  group('mapDioException', () {
    RequestOptions options() => RequestOptions(path: '/v1/x');

    test('maps every DioExceptionType to a stable network code', () {
      final Map<DioExceptionType, String> expected = <DioExceptionType, String>{
        DioExceptionType.connectionTimeout: 'network/timeout',
        DioExceptionType.sendTimeout: 'network/timeout',
        DioExceptionType.receiveTimeout: 'network/timeout',
        DioExceptionType.connectionError: 'network/no-connection',
        DioExceptionType.cancel: 'network/cancelled',
        DioExceptionType.badCertificate: 'network/bad-certificate',
        DioExceptionType.unknown: 'network/unknown',
      };
      expected.forEach((DioExceptionType type, String code) {
        final AppException mapped = mapDioException(
          'GET',
          '/v1/x',
          DioException(requestOptions: options(), type: type),
          StackTrace.current,
        );
        expect(mapped.code, code, reason: '$type');
      });
    });

    test('includes the status code for bad responses', () {
      final AppException mapped = mapDioException(
        'GET',
        '/v1/x',
        DioException.badResponse(
          statusCode: 503,
          requestOptions: options(),
          response: Response<Object?>(
            requestOptions: options(),
            statusCode: 503,
          ),
        ),
        StackTrace.current,
      );
      expect(mapped.code, 'network/http-503');
    });
  });
}
