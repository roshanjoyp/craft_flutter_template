import 'dart:io';

import 'package:craft_flutter_template/core/setup/checks/project_inspector.dart';
import 'package:craft_flutter_template/core/setup/checks/readiness_checks.dart';
import 'package:craft_flutter_template/core/setup/checks/static_setup_checks.dart';
import 'package:craft_flutter_template/core/setup/setup_step.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/project_files.dart';

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('setup_paths_test'));
  tearDown(() => root.deleteSync(recursive: true));

  group('core.pub_get', () {
    test('fails before pub get has run', () {
      writeProjectFile(root, 'pubspec.yaml', 'name: my_app\n');
      final CheckResult result = staticChecks['core.pub_get']!(root);
      expect(result.passed, isFalse);
      expect(result.detail, contains('package_config'));
    });

    test('fails when pubspec.yaml changed after pub get', () {
      final File config = writeProjectFile(
        root,
        '.dart_tool/package_config.json',
        '{}',
      );
      config.setLastModifiedSync(DateTime(2020));
      writeProjectFile(root, 'pubspec.yaml', 'name: my_app\n');
      expect(staticChecks['core.pub_get']!(root).detail, contains('changed'));
    });

    test('passes when pub get is newer than pubspec.yaml', () {
      writeProjectFile(
        root,
        'pubspec.yaml',
        'name: my_app\n',
      ).setLastModifiedSync(DateTime(2020));
      writeProjectFile(root, '.dart_tool/package_config.json', '{}');
      expect(staticChecks['core.pub_get']!(root).passed, isTrue);
    });
  });

  test('androidApplicationId falls back to the Groovy build.gradle', () {
    writeProjectFile(
      root,
      'android/app/build.gradle',
      'applicationId "com.example.groovy"\n',
    );
    expect(androidApplicationId(root), 'com.example.groovy');
  });

  test('fileContainsMarker tells a missing file from an absent marker', () {
    writeProjectFile(root, 'notes.txt', 'TODO_MARKER here\n');
    expect(fileContainsMarker(root, 'notes.txt', 'TODO_MARKER'), isTrue);
    expect(fileContainsMarker(root, 'notes.txt', 'OTHER'), isFalse);
    expect(fileContainsMarker(root, 'missing.txt', 'TODO_MARKER'), isNull);
  });

  test('core.release_signing fails with no Android build file', () {
    final CheckResult result = readinessAutoChecks['core.release_signing']!(
      root,
    );
    expect(result.passed, isFalse);
    expect(result.detail, contains('build.gradle'));
  });

  test('every setup module has a display name', () {
    for (final SetupModule module in SetupModule.values) {
      expect(module.displayName, isNotEmpty);
    }
  });
}
