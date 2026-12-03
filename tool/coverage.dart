/// Test coverage report for non-generated code.
///
/// Runs `flutter test --coverage`, drops generated files (`*.g.dart`,
/// `*.freezed.dart`) from the report, prints the line coverage of the
/// code you actually write, and lists every file with uncovered lines.
///
/// ```bash
/// dart run tool/coverage.dart              # run tests, then report
/// dart run tool/coverage.dart --min 100    # also fail below 100%
/// dart run tool/coverage.dart --no-test    # report the last run only
/// ```
///
/// Writes the filtered report to `coverage/lcov.app.info` for editors
/// and coverage services. Lines that can't run under `flutter test`
/// (code needing a live Firebase project, web-only branches) are marked
/// in the source with `// coverage:ignore-start` / `-end` and a reason,
/// so they never count as covered or uncovered.
library;

import 'dart:io';

/// Suffixes of generated files left out of the report.
const List<String> _generatedSuffixes = <String>['.g.dart', '.freezed.dart'];

/// One source file's line hits from an lcov report.
class _FileCoverage {
  _FileCoverage(this.path, this.record);

  /// Path of the source file, as written by `flutter test`.
  final String path;

  /// The raw lcov record (`SF:` through the line before `end_of_record`).
  final String record;

  /// Line numbers that ran at least once.
  late final List<int> hitLines = _lines(hit: true);

  /// Line numbers that never ran.
  late final List<int> missedLines = _lines(hit: false);

  List<int> _lines({required bool hit}) => <int>[
    for (final RegExpMatch m in RegExp(
      r'^DA:(\d+),(\d+)',
      multiLine: true,
    ).allMatches(record))
      if ((m.group(2) != '0') == hit) int.parse(m.group(1)!),
  ];
}

Future<void> main(List<String> args) async {
  double? minimum;
  bool runTests = true;
  for (int i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--min':
        minimum = double.tryParse(i + 1 < args.length ? args[++i] : '');
        if (minimum == null) _fail('--min needs a percentage, e.g. --min 95');
      case '--no-test':
        runTests = false;
      default:
        _fail('Unknown option ${args[i]}. Use --min <percent> or --no-test.');
    }
  }

  if (runTests) {
    final Process tests = await Process.start(
      'flutter',
      <String>['test', '--coverage'],
      mode: ProcessStartMode.inheritStdio,
      runInShell: Platform.isWindows,
    );
    final int code = await tests.exitCode;
    if (code != 0) _fail('flutter test failed (exit $code).', code: code);
  }

  final File lcov = File('coverage/lcov.info');
  if (!lcov.existsSync()) {
    _fail('No coverage/lcov.info. Run without --no-test first.');
  }

  final List<_FileCoverage> files = <_FileCoverage>[
    for (final String record in lcov.readAsStringSync().split('end_of_record'))
      if (RegExp(r'^SF:(.*)$', multiLine: true).firstMatch(record)
          case final RegExpMatch sf)
        _FileCoverage(sf.group(1)!.trim(), record.trim()),
  ];
  final List<_FileCoverage> app = files
      .where((_FileCoverage f) => !_generatedSuffixes.any(f.path.endsWith))
      .toList();

  File('coverage/lcov.app.info').writeAsStringSync(
    app.map((_FileCoverage f) => '${f.record}\nend_of_record\n').join(),
  );

  int hit = 0;
  int total = 0;
  for (final _FileCoverage file in app) {
    hit += file.hitLines.length;
    total += file.hitLines.length + file.missedLines.length;
  }
  final double percent = total == 0 ? 100 : hit * 100 / total;

  final List<_FileCoverage> gaps =
      app.where((_FileCoverage f) => f.missedLines.isNotEmpty).toList()..sort(
        (_FileCoverage a, _FileCoverage b) =>
            b.missedLines.length.compareTo(a.missedLines.length),
      );
  stdout.writeln('');
  for (final _FileCoverage file in gaps) {
    stdout.writeln(
      '  ${file.missedLines.length.toString().padLeft(4)} uncovered  '
      '${file.path}  (lines ${file.missedLines.join(', ')})',
    );
  }
  stdout.writeln(
    '\nCoverage: ${((percent * 100).floor() / 100).toStringAsFixed(2)}% '
    '($hit of $total lines; ${files.length - app.length} generated files '
    'excluded). Report: coverage/lcov.app.info',
  );

  // Round down, so 99.996% fails a --min 100 gate instead of passing.
  final double floored = (percent * 100).floor() / 100;
  if (minimum != null && floored < minimum) {
    _fail('Coverage ${floored.toStringAsFixed(2)}% is below --min $minimum%.');
  }
}

/// Prints [message] to stderr and exits with [code].
Never _fail(String message, {int code = 1}) {
  stderr.writeln('✗ $message');
  exit(code);
}
