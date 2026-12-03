/// The local server behind `tool/setup_ui.dart`: serves `setup.html`
/// and a small JSON API that runs the generator on this machine.
///
/// Loopback only. Every `/api/*` call must carry the per-session token
/// (header `x-craft-token` or query `t`) and an exact `Host`, so other
/// sites open in the browser cannot drive it (CSRF, DNS rebinding).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../config.dart';
import '../module_catalogue.dart';
import 'generation_job.dart';
import 'generation_request.dart';
import 'server_responses.dart';
import 'system_open.dart';

/// A running setup server.
class SetupServer {
  SetupServer._(this._http, this.token, this.templateRoot, this.pageFile)
    : _scratch = Directory.systemTemp.createTempSync('craft_setup_');

  final HttpServer _http;
  final Directory _scratch;
  final Map<String, GenerationJob> _jobs = {};

  /// Secret required on every API call.
  final String token;

  /// Absolute path of the template repo.
  final String templateRoot;

  /// The `setup.html` file served at `/`.
  final String pageFile;

  /// Time of the last request; drives the idle shutdown.
  DateTime lastActivity = DateTime.now();

  /// Bound loopback port.
  int get port => _http.port;

  /// The URL to open, token included.
  Uri get url => Uri.parse('http://127.0.0.1:$port/?t=$token');

  /// Whether a generation is currently running.
  bool get busy => _jobs.values.any((j) => j.state == JobState.running);

  /// Binds 127.0.0.1 on a free port (or [port]) and starts serving.
  static Future<SetupServer> start({
    required String templateRoot,
    required String pageFile,
    int port = 0,
  }) async {
    final HttpServer http = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      port,
    );
    final SetupServer server = SetupServer._(
      http,
      randomHex(16),
      p.normalize(p.absolute(templateRoot)),
      pageFile,
    );
    http.listen(server._handle);
    return server;
  }

  /// Stops serving and removes scratch files (zips).
  Future<void> close() async {
    await _http.close(force: true);
    if (_scratch.existsSync()) _scratch.deleteSync(recursive: true);
  }

  Future<void> _handle(HttpRequest req) async {
    lastActivity = DateTime.now();
    final HttpResponse res = req.response;
    res.headers.set('cache-control', 'no-store');
    try {
      if (req.headers.value('host') != '127.0.0.1:$port') {
        return sendJson(res, 403, {'error': 'bad host'});
      }
      final String path = req.uri.path;
      if (req.method == 'GET' && path == '/') {
        res.headers.contentType = ContentType.html;
        return res
            .addStream(File(pageFile).openRead())
            .then((_) => res.close());
      }
      if (!path.startsWith('/api/')) {
        return sendJson(res, 404, {'error': 'not found'});
      }
      final String? given =
          req.headers.value('x-craft-token') ?? req.uri.queryParameters['t'];
      if (given != token) return sendJson(res, 401, {'error': 'bad token'});
      final String? origin = req.headers.value('origin');
      if (req.method == 'POST' &&
          origin != null &&
          origin != 'http://127.0.0.1:$port') {
        return sendJson(res, 403, {'error': 'bad origin'});
      }
      return await _route(req, res, p.posix.split(path).skip(2).toList());
    } on Object catch (e) {
      return sendJson(res, 500, {'error': '$e'});
    }
  }

  Future<void> _route(
    HttpRequest req,
    HttpResponse res,
    List<String> seg,
  ) async {
    switch ((req.method, seg)) {
      case ('GET', ['ping']):
        return sendJson(res, 200, {'busy': busy});
      case ('GET', ['catalogue']):
        return sendJson(res, 200, _catalogue());
      case ('POST', ['generate']):
        return _generate(req, res);
      case ('GET', ['jobs', final String id, 'events'])
          when _jobs.containsKey(id):
        return streamJobEvents(_jobs[id]!, res);
      case ('GET', ['jobs', final String id, 'zip']) when _jobs.containsKey(id):
        final String? zip = _jobs[id]!.request.zipPath;
        if (_jobs[id]!.state != JobState.done || zip == null) break;
        res.headers
          ..contentType = ContentType('application', 'zip')
          ..set(
            'content-disposition',
            'attachment; filename="${p.basename(zip)}"',
          );
        return res.addStream(File(zip).openRead()).then((_) => res.close());
      case ('POST', ['jobs', final String id, 'open'])
          when _jobs.containsKey(id):
        final GenerationJob job = _jobs[id]!;
        if (job.state != JobState.done) break;
        return sendJson(res, 200, {
          'opened': await systemOpen(job.request.outDir),
        });
    }
    return sendJson(res, 404, {'error': 'not found'});
  }

  Map<String, Object?> _catalogue() => {
    'modules': [for (final CatalogueEntry e in kCatalogue) e.toJson()],
    'baseDeps': kBaseDeps,
    'baseTree': kBaseTree,
    'outParent': p.dirname(templateRoot),
    'separator': p.separator,
  };

  Future<void> _generate(HttpRequest req, HttpResponse res) async {
    if (busy) {
      return sendJson(res, 409, {'error': 'A generation is already running'});
    }
    final Object? body;
    try {
      body = jsonDecode(await utf8.decodeStream(req));
    } on FormatException {
      return sendJson(res, 400, {'error': 'Request body is not JSON'});
    }
    if (body is! Map<String, Object?>) {
      return sendJson(res, 400, {'error': 'Request body must be an object'});
    }
    final GenerationRequest request;
    try {
      request = GenerationRequest.parse(
        body,
        templateRoot: templateRoot,
        zipDir: _scratch.path,
      );
    } on ConfigException catch (e) {
      return sendJson(res, 400, {'error': e.message});
    }
    final String id = randomHex(6);
    _jobs[id] = await GenerationJob.start(id, request);
    return sendJson(res, 202, {'jobId': id, 'outDir': request.outDir});
  }
}
