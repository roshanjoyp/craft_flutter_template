/// Validation of a `POST /api/generate` body into a runnable request.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import '../config.dart';
import '../gates.dart';

final RegExp _folderName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]{0,79}$');

/// A validated request from the setup page, ready to hand to a job.
class GenerationRequest {
  GenerationRequest._({
    required this.configJson,
    required this.templateRoot,
    required this.outDir,
    required this.zipPath,
    required this.gate,
  });

  /// The `config.json`-shaped part, already validated by
  /// [GeneratorConfig.fromJson] (re-parsed inside the job's isolate).
  final Map<String, Object?> configJson;

  /// Absolute path of the template being generated from.
  final String templateRoot;

  /// Absolute path of the project folder to create.
  final String outDir;

  /// Where to write the optional zip, or `null` for folder only.
  final String? zipPath;

  /// Verification level.
  final GateLevel gate;

  /// Validates [body] against [templateRoot]; throws [ConfigException]
  /// with a message fit to show the user on any problem. [zipDir] is a
  /// scratch folder the zip is written into when one is requested.
  static GenerationRequest parse(
    Map<String, Object?> body, {
    required String templateRoot,
    required String zipDir,
  }) {
    final Map<String, Object?> configJson = {
      'appName': body['appName'],
      'packageId': body['packageId'],
      'description': body['description'],
      'modules': body['modules'],
    };
    GeneratorConfig.fromJson(configJson); // throws on any invalid field

    final Object? parent = body['outParent'];
    final Object? folder = body['folderName'];
    if (parent is! String || parent.trim().isEmpty) {
      throw ConfigException('Choose where to create the project');
    }
    if (folder is! String || !_folderName.hasMatch(folder)) {
      throw ConfigException(
        'Folder name may use letters, digits, "_", "-" and "." only',
      );
    }
    final String parentDir = p.normalize(p.absolute(parent.trim()));
    if (!Directory(parentDir).existsSync()) {
      throw ConfigException('Folder does not exist: $parentDir');
    }
    final String outDir = p.join(parentDir, folder);
    final String root = p.normalize(p.absolute(templateRoot));
    if (p.equals(outDir, root) || p.isWithin(root, outDir)) {
      throw ConfigException(
        'Create the project outside the template folder, e.g. next to it',
      );
    }
    if (FileSystemEntity.typeSync(outDir) != FileSystemEntityType.notFound) {
      throw ConfigException('$outDir already exists — pick another name');
    }

    final Object gateName = body['gate'] ?? GateLevel.analyze.name;
    final GateLevel gate = GateLevel.values.firstWhere(
      (GateLevel g) => g.name == gateName,
      orElse: () => throw ConfigException('Unknown check level "$gateName"'),
    );

    return GenerationRequest._(
      configJson: configJson,
      templateRoot: root,
      outDir: outDir,
      zipPath: body['zip'] == true ? p.join(zipDir, '$folder.zip') : null,
      gate: gate,
    );
  }
}
