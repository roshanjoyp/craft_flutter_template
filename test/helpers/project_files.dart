import 'dart:io';

/// Writes [content] to [relativePath] under [root], creating directories.
///
/// For doctor-check tests that build a fake project tree in a temp folder.
File writeProjectFile(Directory root, String relativePath, String content) {
  final File file = File('${root.path}/$relativePath');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
  return file;
}
