/// One generation run started from the setup page, executed in a
/// background isolate so the synchronous pipeline never blocks the
/// HTTP server while it streams progress.
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import '../config.dart';
import '../gates.dart';
import '../pipeline.dart';
import 'generation_request.dart';

/// Lifecycle of a [GenerationJob].
enum JobState {
  /// The pipeline is still running.
  running,

  /// The pipeline finished and wrote its outputs.
  done,

  /// The pipeline stopped at a failing step.
  failed,
}

/// A running or finished generation, with its log so far.
class GenerationJob {
  GenerationJob._(this.id, this.request);

  /// Short unique id used in `/api/jobs/<id>/…` routes.
  final String id;

  /// What was asked for.
  final GenerationRequest request;

  /// Every log line produced so far.
  final List<String> lines = [];

  /// Current state.
  JobState state = JobState.running;

  /// Staging folder kept for inspection after a failure.
  String? stagingPath;

  // Closed by the port listener once the job leaves JobState.running.
  // ignore: close_sinks
  final StreamController<void> _changes = StreamController.broadcast();

  /// Fires after every new line and on completion.
  Stream<void> get changes => _changes.stream;

  /// Starts [request] in a new isolate and returns the live job.
  static Future<GenerationJob> start(
    String id,
    GenerationRequest request,
  ) async {
    final GenerationJob job = GenerationJob._(id, request);
    final ReceivePort port = ReceivePort();
    port.listen((Object? message) {
      if (message case {'line': final String line}) {
        job.lines.add(line);
      } else if (message case {'ok': final bool ok}) {
        job.state = ok ? JobState.done : JobState.failed;
        job.stagingPath = (message as Map)['stagingPath'] as String?;
        port.close();
      } else {
        // Isolate onError delivers [error, stackTrace].
        job.lines.add('✗ generator crashed: $message');
        job.state = JobState.failed;
        port.close();
      }
      job._changes.add(null);
      if (job.state != JobState.running) job._changes.close();
    });
    await Isolate.spawn(_run, <Object?>[
      port.sendPort,
      request.configJson,
      request.templateRoot,
      request.outDir,
      request.zipPath,
      request.gate.name,
    ], onError: port.sendPort);
    return job;
  }
}

/// Isolate entry point: runs the pipeline and reports back over the
/// [SendPort] in `args[0]` — one `{line}` map per log line, then one
/// final `{ok, stagingPath}` map.
void _run(List<Object?> args) {
  final SendPort out = args[0]! as SendPort;
  try {
    final GenerateResult result = generate(
      GeneratorConfig.fromJson(args[1]! as Map<String, Object?>),
      templateRoot: Directory(args[2]! as String),
      outDir: args[3]! as String,
      outPath: args[4] as String?,
      gate: GateLevel.values.byName(args[5]! as String),
      onLog: (String line) => out.send({'line': line}),
    );
    out.send({'ok': result.ok, 'stagingPath': result.stagingPath});
  } on Object catch (e) {
    // Never leave the page waiting: an unexpected crash is a failure too.
    out.send({'line': '✗ unexpected error: $e'});
    out.send({'ok': false, 'stagingPath': null});
  }
}
