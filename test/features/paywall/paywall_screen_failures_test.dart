import 'package:craft_flutter_template/core/constants/app_constants.dart';
import 'package:craft_flutter_template/core/utils/result.dart';
import 'package:craft_flutter_template/features/paywall/data/subscription_repository_impl.dart';
import 'package:craft_flutter_template/features/paywall/domain/paywall_offering_entity.dart';
import 'package:craft_flutter_template/features/paywall/domain/subscription_repository.dart';
import 'package:craft_flutter_template/features/paywall/domain/subscription_status_entity.dart';
import 'package:craft_flutter_template/features/paywall/presentation/paywall_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The stub store, but purchases and restores fail with a real error.
class _BrokenStoreRepository extends StubSubscriptionRepository {
  static const AppException _error = AppException(
    message: 'The store is unavailable.',
    code: 'paywall/store-problem',
  );

  @override
  Future<Result<SubscriptionStatusEntity>> purchase(
    PaywallPackageEntity package,
  ) async => const Failure<SubscriptionStatusEntity>(_error);

  @override
  Future<Result<SubscriptionStatusEntity>> restorePurchases() async =>
      const Failure<SubscriptionStatusEntity>(_error);
}

/// The stub store with nothing on offer at first, then an offering once
/// the paywall retries.
class _FlakyOfferingRepository extends StubSubscriptionRepository {
  int calls = 0;

  @override
  Future<Result<PaywallOfferingEntity?>> fetchOffering() async {
    calls++;
    if (calls == 1) {
      return const Failure<PaywallOfferingEntity?>(
        AppException(message: 'Offline.'),
      );
    }
    return super.fetchOffering();
  }
}

void main() {
  Future<void> pumpScreen(
    WidgetTester tester,
    SubscriptionRepository repository,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionRepositoryProvider.overrideWith((ref) => repository),
        ],
        child: const MaterialApp(home: PaywallScreen()),
      ),
    );
    await tester.pump(AppConstants.durationStubNetwork);
    await tester.pump();
  }

  testWidgets('a failed purchase shows the store error', (tester) async {
    await pumpScreen(tester, _BrokenStoreRepository());
    await tester.tap(find.text('Buy').first);
    await tester.pump();
    await tester.pump();
    expect(find.text('The store is unavailable.'), findsOneWidget);
  });

  testWidgets('a failed restore shows the store error', (tester) async {
    await pumpScreen(tester, _BrokenStoreRepository());
    await tester.scrollUntilVisible(
      find.text('Restore purchases'),
      AppConstants.space5xl,
    );
    await tester.ensureVisible(find.text('Restore purchases'));
    await tester.pump();
    await tester.tap(find.text('Restore purchases'));
    await tester.pump();
    await tester.pump();
    expect(find.text('The store is unavailable.'), findsOneWidget);
  });

  testWidgets('retry reloads the offering', (tester) async {
    final _FlakyOfferingRepository repository = _FlakyOfferingRepository();
    await pumpScreen(tester, repository);
    expect(find.text('Offline.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump(AppConstants.durationStubNetwork);
    await tester.pump();
    expect(find.text('Go Premium'), findsOneWidget);
  });
}
