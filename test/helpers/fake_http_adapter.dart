import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// An [HttpClientAdapter] that answers every request via [handler] and
/// records the last [RequestOptions] seen for assertions.
class FakeHttpAdapter implements HttpClientAdapter {
  /// Creates an adapter answering every request with [handler].
  FakeHttpAdapter(this.handler);

  /// Produces the canned response (or throws) for each request.
  final Future<ResponseBody> Function(RequestOptions options) handler;

  /// The options of the most recent request.
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastOptions = options;
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

/// A JSON [ResponseBody] with [status], for [FakeHttpAdapter] handlers.
ResponseBody jsonBody(Object payload, int status) => ResponseBody.fromString(
  jsonEncode(payload),
  status,
  headers: <String, List<String>>{
    Headers.contentTypeHeader: <String>[Headers.jsonContentType],
  },
);
