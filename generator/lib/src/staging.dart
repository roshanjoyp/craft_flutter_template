/// Template → staging tree copy with the generation denylist, plus the
/// denylist-aware zip writer.
library;

import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

/// Directory names never copied into (or zipped out of) a generated
/// project, wherever they appear.
const Set<String> kDenyDirNames = {
  '.git',
  'build',
  '.dart_tool',
  'coverage',
  '.idea',
  '.claude',
  'generator',
  'configurator',
  'landing',
  'Pods',
  '.gradle',
  'ephemeral',
};

/// Root-relative paths never copied: template-internal material that
/// means nothing inside a generated app.
const Set<String> kDenyRootPaths = {
  'docs/planning',
  'docs/design',
  'tool/setup_ui.dart',
  '.github/workflows/template_coverage.yml',
  '.github/workflows/landing_pages.yml',
  'CHANGELOG.md',
};

/// File names never copied.
const Set<String> kDenyFileNames = {'custom_lint.log', '.DS_Store'};

/// Whether the root-relative [relative] path is denied.
bool isDenied(String relative) {
  final parts = p.split(relative);
  if (parts.any(kDenyDirNames.contains)) return true;
  if (kDenyFileNames.contains(parts.last)) return true;
  for (final deny in kDenyRootPaths) {
    if (relative == deny || relative.startsWith('$deny/')) return true;
  }
  return false;
}

/// Recursively copies the template at [root] into [staging], skipping
/// denied paths. [staging] must not already exist.
void copyTemplate(Directory root, Directory staging) {
  staging.createSync(recursive: true);
  for (final entity in root.listSync(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final relative = p.relative(entity.path, from: root.path);
    if (isDenied(relative)) continue;
    final target = File(p.join(staging.path, relative));
    target.parent.createSync(recursive: true);
    entity.copySync(target.path);
  }
}

/// Copies every non-denied file under [staging] into the new folder
/// [target], which must not exist yet.
void copyProjectTree(Directory staging, Directory target) {
  if (target.existsSync()) {
    throw StateError('output folder already exists: ${target.path}');
  }
  target.createSync(recursive: true);
  for (final entity in staging.listSync(recursive: true)) {
    if (entity is! File) continue;
    final rel = p.relative(entity.path, from: staging.path);
    if (isDenied(rel)) continue;
    final out = File(p.join(target.path, rel));
    out.parent.createSync(recursive: true);
    entity.copySync(out.path);
  }
}

/// Zips every non-denied file under [staging] into [outPath].
///
/// In-memory and fully synchronous on purpose: `ZipFileEncoder.addFile`
/// became async in archive 4.x, and unawaited adds close as an empty
/// archive — the pipeline is a sync call chain.
void writeProjectZip(Directory staging, String outPath) {
  final archive = Archive();
  for (final entity in staging.listSync(recursive: true)) {
    if (entity is! File) continue;
    final rel = p.relative(entity.path, from: staging.path);
    if (isDenied(rel)) continue;
    archive.addFile(ArchiveFile.typedData(rel, entity.readAsBytesSync()));
  }
  File(outPath).writeAsBytesSync(ZipEncoder().encodeBytes(archive));
}
