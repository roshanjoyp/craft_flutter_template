/// Progress log shared by the pipeline and its live listeners.
library;

/// Collects pipeline log lines and forwards each to an optional
/// listener as it is written (the local setup server streams these to
/// the browser).
class GenerationLog {
  /// Creates a log that notifies [listener] of every line.
  GenerationLog([this._listener]);

  final void Function(String line)? _listener;

  /// Every line written so far, in order.
  final List<String> lines = [];

  /// Records [line] and notifies the listener.
  void add(String line) {
    lines.add(line);
    _listener?.call(line);
  }
}
