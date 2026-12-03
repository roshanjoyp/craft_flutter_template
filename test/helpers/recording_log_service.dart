import 'package:craft_flutter_template/core/services/log_service/log_service.dart';

/// A [LogService] that records every call for assertions.
class RecordingLogService implements LogService {
  /// Messages received, prefixed with their level.
  final List<String> lines = <String>[];

  /// When `true`, every call throws to exercise failure paths.
  bool shouldThrow = false;

  /// Levels that throw even when [shouldThrow] is `false`, to fail one
  /// call while the error path's own logging still succeeds.
  final Set<String> throwOn = <String>{};

  void _add(String level, String message) {
    if (shouldThrow || throwOn.contains(level)) {
      throw StateError('logger down');
    }
    lines.add('$level: $message');
  }

  @override
  void debug(String message, [dynamic error, StackTrace? stackTrace]) =>
      _add('debug', message);

  @override
  void info(String message, [dynamic error, StackTrace? stackTrace]) =>
      _add('info', message);

  @override
  void warning(String message, [dynamic error, StackTrace? stackTrace]) =>
      _add('warning', message);

  @override
  void error(String message, [dynamic error, StackTrace? stackTrace]) =>
      _add('error', message);

  @override
  void wtf(String message, [dynamic error, StackTrace? stackTrace]) =>
      _add('wtf', message);
}
