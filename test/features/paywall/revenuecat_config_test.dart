import 'package:craft_flutter_template/core/config/revenuecat/revenuecat_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only mobile and macOS have a store integration', () {
    final Map<TargetPlatform, bool> expected = <TargetPlatform, bool>{
      TargetPlatform.android: true,
      TargetPlatform.iOS: true,
      TargetPlatform.macOS: true,
      TargetPlatform.linux: false,
      TargetPlatform.windows: false,
      TargetPlatform.fuchsia: false,
    };
    expected.forEach((TargetPlatform platform, bool supported) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        RevenueCatConfig.isPlatformSupported,
        supported,
        reason: '$platform',
      );
    });
    debugDefaultTargetPlatformOverride = null;
  });
}
