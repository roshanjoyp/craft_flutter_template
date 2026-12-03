/// Response helpers for the setup server: JSON replies, the job
/// progress event stream, and random ids.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'generation_job.dart';

/// Server-Sent Events: every log line (`line`), then one `end` event.
Future<void> streamJobEvents(GenerationJob job, HttpResponse res) async {
  res
    ..bufferOutput = false
    ..headers.contentType = ContentType(
      'text',
      'event-stream',
      charset: 'utf-8',
    );
  var sent = 0;
  var ended = false;
  void flush() {
    for (; sent < job.lines.length; sent++) {
      res.write('event: line\ndata: ${jsonEncode(job.lines[sent])}\n\n');
    }
    if (job.state == JobState.running || ended) return;
    ended = true;
    final Map<String, Object?> end = {
      'state': job.state.name,
      'outDir': job.request.outDir,
      'hasZip': job.request.zipPath != null,
      'stagingPath': job.stagingPath,
    };
    res.write('event: end\ndata: ${jsonEncode(end)}\n\n');
  }

  flush();
  if (job.state == JobState.running) {
    await job.changes.forEach((_) => flush());
    flush(); // covers a finish that raced the subscription
  }
  await res.close();
}

/// Writes [body] as JSON with [status] and closes the response.
Future<void> sendJson(HttpResponse res, int status, Object body) {
  res
    ..statusCode = status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(body));
  return res.close();
}

/// [bytes] cryptographically random bytes as lowercase hex.
String randomHex(int bytes) {
  final Random rng = Random.secure();
  return [
    for (var i = 0; i < bytes; i++)
      rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}
