import 'dart:convert';
import 'dart:io';

import 'package:craft_generator/setup_server.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

final String _root = () {
  final String cwd = Directory.current.path;
  return File(p.join(cwd, 'setup', 'setup.dart')).existsSync()
      ? cwd
      : p.dirname(cwd);
}();

void main() {
  late SetupServer server;
  late Directory out;
  final HttpClient client = HttpClient();

  setUp(() async {
    out = Directory.systemTemp.createTempSync('craft_setup_out_');
    final File page = File(p.join(out.path, 'setup.html'))
      ..writeAsStringSync('<!DOCTYPE html><title>t</title>');
    server = await SetupServer.start(templateRoot: _root, pageFile: page.path);
  });

  tearDown(() async {
    await server.close();
    out.deleteSync(recursive: true);
  });

  Future<(int, String)> call(
    String method,
    String path, {
    Object? body,
    bool token = true,
    String? host,
    String? origin,
  }) async {
    final HttpClientRequest req = await client.openUrl(
      method,
      Uri.parse('http://127.0.0.1:${server.port}$path'),
    );
    if (token) req.headers.set('x-craft-token', server.token);
    if (host != null) req.headers.set('host', host);
    if (origin != null) req.headers.set('origin', origin);
    if (body != null) req.write(jsonEncode(body));
    final HttpClientResponse res = await req.close();
    return (
      res.statusCode,
      await const Utf8Decoder(allowMalformed: true).bind(res).join(),
    );
  }

  Map<String, Object?> config(Map<String, Object?> extra) => {
    'appName': 'Snack Box',
    'packageId': 'com.example.snackbox',
    'description': 'Orders snacks without leaving the desk.',
    'modules': {'firebase': false, 'push': false},
    'outParent': out.path,
    'folderName': 'snack_box',
    'gate': 'none',
    ...extra,
  };

  test('serves the page without a token', () async {
    final (int status, String body) = await call('GET', '/', token: false);
    expect(status, 200);
    expect(body, contains('<title>t</title>'));
  });

  test(
    'rejects a missing token, a foreign Host, and a foreign Origin',
    () async {
      expect((await call('GET', '/api/catalogue', token: false)).$1, 401);
      expect((await call('GET', '/api/ping', host: 'evil.test')).$1, 403);
      final (int status, _) = await call(
        'POST',
        '/api/generate',
        body: config({}),
        origin: 'https://evil.test',
      );
      expect(status, 403);
      expect(Directory(p.join(out.path, 'snack_box')).existsSync(), isFalse);
    },
  );

  test('catalogue lists every module', () async {
    final (int status, String body) = await call('GET', '/api/catalogue');
    expect(status, 200);
    final Map<String, Object?> json = jsonDecode(body) as Map<String, Object?>;
    expect((json['modules']! as List).length, 4);
    expect(json['outParent'], p.dirname(_root));
  });

  test('invalid requests are refused with a readable reason', () async {
    final (int s1, String b1) = await call(
      'POST',
      '/api/generate',
      body: config({'packageId': 'Bad'}),
    );
    expect(s1, 400);
    expect(b1, contains('packageId'));

    final (int s2, String b2) = await call(
      'POST',
      '/api/generate',
      body: config({'outParent': _root}),
    );
    expect(s2, 400);
    expect(b2, contains('outside the template'));
  });

  test(
    'generates a project folder and zip, streaming progress',
    () async {
      final (int status, String body) = await call(
        'POST',
        '/api/generate',
        body: config({'zip': true}),
      );
      expect(status, 202, reason: body);
      final String id = (jsonDecode(body) as Map)['jobId'] as String;

      final (_, String events) = await call('GET', '/api/jobs/$id/events');
      expect(events, contains('event: line'));
      expect(events, contains('"state":"done"'), reason: events);

      final Directory project = Directory(p.join(out.path, 'snack_box'));
      expect(
        File(p.join(project.path, 'README.md')).readAsStringSync(),
        startsWith('# Snack Box'),
      );
      expect(
        Directory(
          p.join(project.path, 'lib', 'features', 'onboarding'),
        ).existsSync(),
        isFalse,
        reason: 'unselected modules are removed',
      );
      expect(
        File(p.join(project.path, 'tool', 'setup_ui.dart')).existsSync(),
        isFalse,
      );
      expect(
        File(
          p.join(project.path, '.github', 'workflows', 'template_coverage.yml'),
        ).existsSync(),
        isFalse,
        reason: 'the 100% gate is for the template only',
      );
      expect(
        File(
          p.join(project.path, '.github', 'workflows', 'landing_pages.yml'),
        ).existsSync(),
        isFalse,
        reason: 'the landing page deploy is for the template only',
      );
      expect(Directory(p.join(project.path, 'landing')).existsSync(), isFalse);
      expect(
        File(p.join(project.path, 'tool', 'coverage.dart')).existsSync(),
        isTrue,
      );
      expect((await call('GET', '/api/jobs/$id/zip')).$1, 200);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
