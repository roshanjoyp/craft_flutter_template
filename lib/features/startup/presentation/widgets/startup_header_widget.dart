import 'package:craft_flutter_template/core/core.dart';
import 'package:flutter/material.dart';

/// The startup screen's header: monogram mark, app name, and tagline.
///
/// Takes [appName] rather than reading [AppConstants.appName] itself so
/// tests (the startup golden) can pin the name: generated apps rename
/// the constant, and the screenshot must not change with it.
class StartupHeaderWidget extends StatelessWidget {
  /// Creates a [StartupHeaderWidget] showing [appName].
  const StartupHeaderWidget({super.key, required this.appName});

  /// The name shown under the monogram; its first letter is the mark.
  final String appName;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: AppConstants.space5xl,
          height: AppConstants.space5xl,
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          ),
          alignment: Alignment.center,
          child: AppText.headingLarge(
            appName.substring(0, 1).toUpperCase(),
            color: AppColors.textOnAccent,
          ),
        ),
        const SizedBox(height: AppConstants.spaceXl),
        AppText.headingMedium(appName, textAlign: TextAlign.center),
        const SizedBox(height: AppConstants.spaceXs),
        AppText.bodySmall(
          'Clean Riverpod Architecture Flutter Template',
          color: AppColors.textSecondary,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
