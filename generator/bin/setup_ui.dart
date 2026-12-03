/// Local setup page server:
///   dart run craft_generator:setup_ui [--template-root DIR] [--port N]
///       [--no-open]
///
/// Usually started through `dart run tool/setup_ui.dart` from the
/// template root, which installs this package's dependencies first.
library;

// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:io';

import 'package:craft_generator/setup_server.dart';
import 'package:path/path.dart' as p;

/// Shut down after this long without a request and no running job.
const Duration kIdleTimeout = Duration(minutes: 30);

Future<void> main(List<String> args) async {
  String? templateRoot;
  int port = 0;
  bool open = true;
  for (int i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--template-root':
        templateRoot = args[++i];
      case '--port':
        port = int.parse(args[++i]);
      case '--no-open':
        open = false;
      default:
        stderr.writeln('unknown flag: ${args[i]}');
        exit(64);
    }
  }

  final String root = templateRoot ?? _guessTemplateRoot();
  if (!File(p.join(root, 'setup', 'setup.dart')).existsSync()) {
    stderr.writeln('✗ $root is not the template root; pass --template-root');
    exit(2);
  }

  final SetupServer server = await SetupServer.start(
    templateRoot: root,
    pageFile: p.join(root, 'generator', 'web', 'setup.html'),
    port: port,
  );
  print('');
  print('  CRAFT setup is running at:');
  print('  ${server.url}');
  print('');
  print('  Keep this terminal open while you use the page.');
  print('  Press Ctrl-C to stop.');
  if (open && !await systemOpen(server.url.toString())) {
    print('  (Could not open a browser — paste the link above into one.)');
  }

  Future<void> shutdown(String why) async {
    print('\n  Stopping setup server ($why).');
    await server.close();
    exit(0);
  }

  ProcessSignal.sigint.watch().listen((_) => shutdown('Ctrl-C'));
  Timer.periodic(const Duration(minutes: 1), (_) {
    final Duration idle = DateTime.now().difference(server.lastActivity);
    if (!server.busy && idle > kIdleTimeout) shutdown('idle for 30 minutes');
  });
}

/// The template root: cwd when it holds setup/setup.dart, else parent.
String _guessTemplateRoot() {
  final String cwd = Directory.current.path;
  if (File(p.join(cwd, 'setup', 'setup.dart')).existsSync()) return cwd;
  return p.dirname(cwd);
}
