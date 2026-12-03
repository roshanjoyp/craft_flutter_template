import 'package:craft_flutter_template/core/config/app_env.dart';
import 'package:craft_flutter_template/core/config/app_flavor.dart';
import 'package:craft_flutter_template/core/config/firebase/firebase_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(AppFlavor.reset);

  test('currentOptions reads the options file for every flavor', () {
    for (final AppEnv env in AppEnv.values) {
      AppFlavor.reset();
      AppFlavor.initialize(env);
      try {
        expect(FirebaseConfig.currentOptions.projectId, isNotEmpty);
      } on UnsupportedError catch (e) {
        // The shipped placeholders (and configured files on platforms
        // flutterfire skipped) refuse with a setup hint.
        expect(e.message, contains('flutterfire'));
      }
    }
  });
}
