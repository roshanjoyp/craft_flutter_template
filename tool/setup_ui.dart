/// Opens the CRAFT setup page: pick an app name, package and modules in
/// the browser, then generate a ready-to-run project folder.
///
/// Usage (from the template root):
///   dart run tool/setup_ui.dart
///
/// Installs the generator's dependencies on first run, then starts a
/// local-only server and opens the page in your default browser.
/// Template-only: never copied into generated projects.
library;

// ignore_for_file: avoid_print

import 'dart:io';

Future<void> main(List<String> args) async {
  final String generatorDir = '${Directory.current.path}/generator';
  if (!File('$generatorDir/pubspec.yaml').existsSync()) {
    stderr.writeln('✗ Run this from the template root (where generator/ is).');
    exit(2);
  }

  print('Preparing the setup page (first run downloads a few packages)…');
  final ProcessResult pubGet = await Process.run(
    'dart',
    <String>['pub', 'get'],
    workingDirectory: generatorDir,
    runInShell: Platform.isWindows,
  );
  if (pubGet.exitCode != 0) {
    stderr
      ..writeln('✗ Could not install the generator dependencies:')
      ..writeln(pubGet.stdout)
      ..writeln(pubGet.stderr);
    exit(pubGet.exitCode);
  }

  final Process server = await Process.start(
    'dart',
    <String>[
      'run',
      'craft_generator:setup_ui',
      '--template-root',
      Directory.current.path,
      ...args,
    ],
    workingDirectory: generatorDir,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );
  exit(await server.exitCode);
}
