/// The generation pipeline: staging copy → subtract modules → rename →
/// gate → zip and/or project folder.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import 'config.dart';
import 'gates.dart';
import 'generation_log.dart';
import 'markers.dart';
import 'module_registry.dart';
import 'project_readme.dart';
import 'pruning.dart';
import 'staging.dart';

/// Outcome of a [generate] run.
class GenerateResult {
  /// Creates a result record.
  const GenerateResult({
    required this.ok,
    required this.log,
    this.zipPath,
    this.outDir,
    this.stagingPath,
  });

  /// Whether the pipeline completed and the zip was written.
  final bool ok;

  /// Step-by-step progress/failure log.
  final List<String> log;

  /// The produced zip, when [ok] and a zip was requested.
  final String? zipPath;

  /// The produced project folder, when [ok] and a folder was requested.
  final String? outDir;

  /// The staging dir, when kept (failures or `keepStaging`).
  final String? stagingPath;
}

/// Runs the full pipeline for [config] against the template at
/// [templateRoot], writing a zip to [outPath] and/or a ready project
/// folder to [outDir] (at least one is required; [outDir] must not
/// exist yet). Every log line is also passed to [onLog] as it happens.
GenerateResult generate(
  GeneratorConfig config, {
  required Directory templateRoot,
  String? outPath,
  String? outDir,
  GateLevel gate = GateLevel.analyze,
  bool keepStaging = false,
  void Function(String line)? onLog,
}) {
  if (outPath == null && outDir == null) {
    throw ArgumentError('generate needs outPath, outDir, or both');
  }
  final log = GenerationLog(onLog);
  var finished = false;
  final excluded = config.excluded;
  final staging = Directory(
    p.join(
      Directory.systemTemp.path,
      'craft_gen_${DateTime.now().millisecondsSinceEpoch}',
    ),
  );

  GenerateResult fail(String message) {
    log.add('✗ $message');
    return GenerateResult(
      ok: false,
      log: log.lines,
      stagingPath: staging.existsSync() ? staging.path : null,
    );
  }

  try {
    if (outDir != null &&
        FileSystemEntity.typeSync(outDir) != FileSystemEntityType.notFound) {
      return fail('output folder already exists: $outDir');
    }

    // 1. Copy.
    copyTemplate(templateRoot, staging);
    log.add('✓ copied template → ${staging.path}');

    // 2. Replace CRAFT's README with one describing the user's app.
    File(
      p.join(staging.path, 'README.md'),
    ).writeAsStringSync(buildProjectReadme(config));
    log.add('✓ wrote project README');

    // 3. Delete excluded modules' owned files.
    for (final id in excluded) {
      final deleted = deleteModuleFiles(staging, kModules[id]!);
      log.add('✓ removed $id ($deleted files)');
    }

    // 4. Marker pass over remaining text files.
    var stripped = 0;
    for (final entity in staging.listSync(recursive: true)) {
      if (entity is! File) continue;
      final ext = p.extension(entity.path);
      if (ext != '.dart' && ext != '.yaml' && ext != '.yml') continue;
      final source = entity.readAsStringSync();
      if (!source.contains('MODULE(')) continue;
      final (_, errors) = scanMarkers(source, knownIds: kModules.keys.toSet());
      if (errors.isNotEmpty) {
        return fail(
          'invalid markers in ${p.relative(entity.path, from: staging.path)}: '
          '${errors.join('; ')}',
        );
      }
      entity.writeAsStringSync(stripMarkers(source, excluded: excluded));
      stripped++;
    }
    log.add('✓ marker pass ($stripped files)');

    // 5. Prune pubspec deps and checklist items.
    final pubspec = File(p.join(staging.path, 'pubspec.yaml'));
    var pubspecSource = pubspec.readAsStringSync();
    final checklist = File(p.join(staging.path, 'checklist.yaml'));
    var checklistSource = checklist.readAsStringSync();
    for (final id in excluded) {
      pubspecSource = prunePubspecDeps(
        pubspecSource,
        kModules[id]!.pubspecDeps,
      );
      checklistSource = pruneChecklistItems(
        checklistSource,
        kModules[id]!.checklistPrefixes,
      );
    }
    pubspec.writeAsStringSync(pubspecSource);
    checklist.writeAsStringSync(checklistSource);
    log.add('✓ pruned pubspec + checklist');

    // 6. Rename to the requested app identity.
    final rename = Process.runSync('dart', [
      'setup/setup.dart',
      '--display-name',
      config.appName,
      '--package',
      config.packageId,
      '--description',
      config.description,
      '--yes',
      '--no-branding',
    ], workingDirectory: staging.path);
    if (rename.exitCode != 0) {
      return fail('rename failed:\n${rename.stdout}\n${rename.stderr}');
    }
    log.add('✓ renamed to ${config.packageId}');

    // 7. Gates.
    for (final step in runGates(staging, gate)) {
      if (!step.ok) return fail('${step.label} failed:\n${step.output}');
      log.add('✓ ${step.label}');
    }

    // 8. Outputs (denylist re-applied: gates create .dart_tool etc.).
    if (outPath != null) {
      writeProjectZip(staging, outPath);
      log.add('✓ wrote $outPath');
    }
    if (outDir != null) {
      copyProjectTree(staging, Directory(outDir));
      log.add('✓ created $outDir');
    }
    finished = true;

    return GenerateResult(
      ok: true,
      log: log.lines,
      zipPath: outPath,
      outDir: outDir,
      stagingPath: keepStaging ? staging.path : null,
    );
  } on StateError catch (e) {
    return fail(e.message);
  } finally {
    if (!keepStaging && finished) staging.deleteSync(recursive: true);
  }
}
