import 'dart:io';

import 'package:craft_flutter_template/core/setup/checks/check_result.dart';
import 'package:craft_flutter_template/core/setup/checks/firebase_static_checks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/project_files.dart';

void main() {
  late Directory root;
  const List<String> optionsFiles = <String>[
    'lib/core/config/firebase/firebase_options_dev.dart',
    'lib/core/config/firebase/firebase_options_staging.dart',
    'lib/core/config/firebase/firebase_options_prod.dart',
  ];

  setUp(() => root = Directory.systemTemp.createTempSync('firebase_checks'));
  tearDown(() => root.deleteSync(recursive: true));

  group('firebase.enabled', () {
    test('fails and names every file that is missing or a placeholder', () {
      writeProjectFile(
        root,
        optionsFiles.first,
        '// FIREBASE_OPTIONS_PLACEHOLDER\n',
      );
      final CheckResult result = firebaseStaticChecks['firebase.enabled']!(
        root,
      );
      expect(result.passed, isFalse);
      for (final String path in optionsFiles) {
        expect(result.detail, contains(path));
      }
    });

    test('passes once every flavor has real options', () {
      for (final String path in optionsFiles) {
        writeProjectFile(root, path, 'class DefaultFirebaseOptions {}\n');
      }
      expect(firebaseStaticChecks['firebase.enabled']!(root).passed, isTrue);
    });
  });
}
