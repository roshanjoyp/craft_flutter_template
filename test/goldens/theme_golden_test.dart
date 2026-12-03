// Real-font goldens are only pixel-stable on the OS that made them.
@TestOn('mac-os')
library;

import 'package:craft_flutter_template/app/theme/app_theme.dart';
import 'package:craft_flutter_template/core/core.dart';
// MODULE(firebase): begin
// MODULE(revenuecat): begin
// MODULE(push): begin
import 'package:craft_flutter_template/features/setup_status/presentation/setup_status_screen.dart';
// MODULE(onboarding): begin
import 'package:craft_flutter_template/features/startup/presentation/startup_view.dart';
// MODULE(onboarding): end
// MODULE(push): end
// MODULE(revenuecat): end
// MODULE(firebase): end
import 'package:flutter/material.dart';
// MODULE(firebase): begin
// MODULE(revenuecat): begin
// MODULE(push): begin
import 'package:flutter_riverpod/flutter_riverpod.dart';
// MODULE(push): end
// MODULE(revenuecat): end
// MODULE(firebase): end
import 'package:flutter_test/flutter_test.dart';

/// Golden tests for the theme (light + dark) and the core widget set.
///
/// macOS-only (see `@TestOn` above and `test/flutter_test_config.dart`).
/// Regenerate: `flutter test --update-goldens test/goldens`.
void main() {
  Future<void> pumpGallery(WidgetTester tester, ThemeData theme) async {
    tester.view.physicalSize = const Size(800, 1300);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: const _ThemeGallery(),
      ),
    );
  }

  group('theme goldens', () {
    testWidgets('dark theme gallery', (WidgetTester tester) async {
      await pumpGallery(tester, AppTheme.darkTheme);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/theme_gallery_dark.png'),
      );
    });

    testWidgets('light theme gallery', (WidgetTester tester) async {
      await pumpGallery(tester, AppTheme.lightTheme);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/theme_gallery_light.png'),
      );
    });

    // The setup-status golden captures the firebase/revenuecat/push
    // sections, so it only holds when all three modules are present;
    // nested regions remove it when any of them is excluded.
    // MODULE(firebase): begin
    // MODULE(revenuecat): begin
    // MODULE(push): begin
    testWidgets('setup status screen (dark)', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            home: const SetupStatusScreen(),
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/setup_status_screen_dark.png'),
      );
    });
    // Hub golden shows every module's tile — only holds when all are on.
    // MODULE(onboarding): begin
    testWidgets('startup hub (dark)', (WidgetTester tester) async {
      AppFlavor.initialize(AppEnv.development);
      addTearDown(AppFlavor.reset);
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            home: const StartupView(appName: 'Craft'), // pinned across renames
          ),
        ),
      );
      // Let startup logic run to completion so the hub state is pinned.
      await tester.pump();
      await tester.pump(AppConstants.durationSplash);
      await tester.pump();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/startup_hub_dark.png'),
      );
    });
    // MODULE(onboarding): end
    // MODULE(push): end
    // MODULE(revenuecat): end
    // MODULE(firebase): end
  });
}

/// A single-screen sampler of the core widget set and typography, used
/// to pin the theme's look in goldens.
class _ThemeGallery extends StatelessWidget {
  const _ThemeGallery();

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(title: const Text('Theme Gallery')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        children: [
          AppText.headingLarge('Heading Large'),
          AppText.headingMedium('Heading Medium'),
          AppText.headingSmall('Heading Small'),
          AppText.bodyLarge('Body large — the quick brown fox.'),
          AppText.bodyMedium('Body medium — the quick brown fox.'),
          AppText.bodySmall('Body small — the quick brown fox.'),
          AppText.caption('Caption — the quick brown fox.'),
          const AppDivider(),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Display name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AppButton(label: 'Primary action', onPressed: () {}),
          const SizedBox(height: AppConstants.spaceXs),
          Row(
            children: [
              TextButton(onPressed: () {}, child: const Text('Text')),
              const SizedBox(width: AppConstants.spaceXs),
              OutlinedButton(onPressed: () {}, child: const Text('Outlined')),
            ],
          ),
          const AppDivider(),
          const Row(
            children: [
              AppIconBadge(
                icon: Icons.check_rounded,
                color: AppColors.success,
                background: AppColors.successLight,
              ),
              SizedBox(width: AppConstants.spaceXs),
              AppIconBadge(
                icon: Icons.priority_high_rounded,
                color: AppColors.error,
                background: AppColors.errorLight,
              ),
              SizedBox(width: AppConstants.spaceXs),
              AppIconBadge(
                icon: Icons.front_hand_outlined,
                color: AppColors.warning,
                background: AppColors.warningLight,
              ),
              SizedBox(width: AppConstants.spaceXs),
              AppIconBadge(
                icon: Icons.play_arrow_rounded,
                color: AppColors.textSecondary,
                background: AppColors.backgroundTertiary,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AppNavTile(
            icon: Icons.explore_outlined,
            label: 'Navigation tile',
            sublabel: 'Fixed-geometry hub row',
            onTap: () {},
          ),
          const SizedBox(height: AppConstants.spaceMd),
          const AppInfoBanner(
            message: 'An inline hint banner with an icon and message.',
          ),
          const SizedBox(height: AppConstants.spaceMd),
          const AppError(message: 'Something went wrong.'),
        ],
      ),
    );
  }
}
