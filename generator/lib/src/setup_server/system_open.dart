/// Opens a URL or folder with the operating system's default handler.
library;

import 'dart:io';

/// Opens [target] (a URL or an absolute folder path) in the default
/// browser or file manager. Returns whether the launch command started.
Future<bool> systemOpen(String target) async {
  final (
    String command,
    List<String> args,
  ) = switch (Platform.operatingSystem) {
    'macos' => ('open', [target]),
    'windows' => ('explorer', [target]),
    _ => ('xdg-open', [target]),
  };
  try {
    await Process.start(command, args, mode: ProcessStartMode.detached);
    return true;
  } on ProcessException {
    return false;
  }
}
