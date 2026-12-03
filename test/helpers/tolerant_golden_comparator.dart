import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Largest share of differing pixels still treated as a match.
///
/// Real-font goldens pick up anti-aliasing drift between Flutter
/// releases (measured: up to 0.13% on the 2026-12 upgrade). Layout,
/// color, or content changes produce far larger diffs, so 0.25% absorbs
/// rasterizer noise without hiding real visual regressions.
const double kGoldenDiffTolerance = 0.0025;

/// A [LocalFileComparator] that passes images differing from the golden
/// by at most [kGoldenDiffTolerance] of their pixels.
///
/// Failures still write the usual diff images to `failures/` next to the
/// test, so a real regression is as easy to inspect as before.
class TolerantGoldenComparator extends LocalFileComparator {
  /// Creates a comparator resolving goldens relative to [testFile].
  TolerantGoldenComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final ComparisonResult result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= kGoldenDiffTolerance) {
      result.dispose();
      return true;
    }
    final String error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
