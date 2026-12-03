import 'dart:async';

import 'package:craft_flutter_template/core/utils/result.dart';
import 'package:craft_flutter_template/features/paywall/data/revenuecat_subscription_repository_impl.dart';
import 'package:craft_flutter_template/features/paywall/domain/paywall_offering_entity.dart';
import 'package:craft_flutter_template/features/paywall/domain/subscription_status_entity.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The channel every static `Purchases` call goes through.
const MethodChannel _channel = MethodChannel('purchases_flutter');

/// The JSON the native side sends for a customer, subscribed or not.
Map<String, Object?> _customerJson({required bool subscribed}) {
  const String date = '2026-01-01T00:00:00Z';
  final Map<String, Object?> active = <String, Object?>{
    if (subscribed)
      'premium': <String, Object?>{
        'identifier': 'premium',
        'isActive': true,
        'willRenew': true,
        'latestPurchaseDate': date,
        'originalPurchaseDate': date,
        'productIdentifier': 'prod_monthly',
        'isSandbox': true,
      },
  };
  return <String, Object?>{
    'entitlements': <String, Object?>{'all': active, 'active': active},
    'allPurchaseDates': <String, Object?>{},
    'activeSubscriptions': <String>[],
    'allPurchasedProductIdentifiers': <String>[],
    'nonSubscriptionTransactions': <Object>[],
    'firstSeen': date,
    'originalAppUserId': 'user-1',
    'allExpirationDates': <String, Object?>{},
    'requestDate': date,
  };
}

/// The JSON the native side sends for offerings, with an optional current.
Map<String, Object?> _offeringsJson({required bool withCurrent}) {
  final Map<String, Object?> offering = <String, Object?>{
    'identifier': 'default',
    'serverDescription': 'Main paywall',
    'metadata': <String, Object>{},
    'availablePackages': <Object>[
      <String, Object?>{
        'identifier': r'$rc_monthly',
        'packageType': 'MONTHLY',
        'product': <String, Object?>{
          'identifier': 'prod_monthly',
          'description': 'Full access, billed monthly.',
          'title': 'Premium',
          'price': 4.99,
          'priceString': r'$4.99',
          'currencyCode': 'USD',
        },
        'presentedOfferingContext': <String, Object?>{
          'offeringIdentifier': 'default',
        },
      },
    ],
  };
  return <String, Object?>{
    'all': <String, Object?>{if (withCurrent) 'default': offering},
    if (withCurrent) 'current': offering,
  };
}

const PaywallPackageEntity _monthly = PaywallPackageEntity(
  id: r'$rc_monthly',
  title: 'Premium',
  description: 'Full access, billed monthly.',
  priceString: r'$4.99',
  periodLabel: 'Monthly',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final Map<String, Object?> subscribed = _customerJson(subscribed: true);
  late Map<String, Object? Function()> answers;
  late RevenueCatSubscriptionRepositoryImpl repository;

  setUp(() {
    answers = <String, Object? Function()>{
      'getCustomerInfo': () => subscribed,
      'restorePurchases': () => subscribed,
      'getOfferings': () => _offeringsJson(withCurrent: true),
      'purchasePackage': () => <String, Object?>{
        'customerInfo': subscribed,
        'transaction': <String, Object?>{
          'transactionIdentifier': 't1',
          'productIdentifier': 'prod_monthly',
          'purchaseDate': '2026-01-01T00:00:00Z',
        },
      },
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (MethodCall call) async {
          final Object? Function()? answer = answers[call.method];
          return answer?.call();
        });
    repository = RevenueCatSubscriptionRepositoryImpl();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  test('fetchStatus and restorePurchases map the customer info', () async {
    expect((await repository.fetchStatus()).getOrNull()!.isSubscribed, isTrue);
    expect(
      (await repository.restorePurchases()).getOrNull()!.isSubscribed,
      isTrue,
    );
  });

  test('fetchOffering maps the current offering, or null', () async {
    final PaywallOfferingEntity? offering = (await repository.fetchOffering())
        .getOrNull();
    expect(offering!.packages.single.id, r'$rc_monthly');

    answers['getOfferings'] = () => _offeringsJson(withCurrent: false);
    expect((await repository.fetchOffering()).getOrNull(), isNull);
  });

  test('purchase buys a package from the last offering', () async {
    final Result<SubscriptionStatusEntity> missing = await repository.purchase(
      _monthly,
    );
    missing.fold(
      onSuccess: (_) => fail('expected package-not-found'),
      onFailure: (AppException e) =>
          expect(e.code, 'paywall/package-not-found'),
    );

    await repository.fetchOffering();
    final Result<SubscriptionStatusEntity> bought = await repository.purchase(
      _monthly,
    );
    expect(bought.getOrNull()!.isSubscribed, isTrue);
  });

  test('SDK errors become Failures', () async {
    answers['getCustomerInfo'] = () =>
        throw PlatformException(code: '2', message: 'store problem');
    expect((await repository.fetchStatus()).isFailure, isTrue);
  });

  test('watchStatus seeds a value, follows updates, and maps errors', () async {
    final List<Object> seen = <Object>[];
    final StreamSubscription<SubscriptionStatusEntity> sub = repository
        .watchStatus()
        .listen(seen.add, onError: seen.add);
    await pumpEventQueue();
    expect(seen.single, isA<SubscriptionStatusEntity>());
    await sub.cancel();

    answers['getCustomerInfo'] = () =>
        throw PlatformException(code: '2', message: 'store problem');
    final List<Object> failed = <Object>[];
    final StreamSubscription<SubscriptionStatusEntity> failing = repository
        .watchStatus()
        .listen(failed.add, onError: failed.add);
    await pumpEventQueue();
    expect(failed.single, isA<AppException>());
    await failing.cancel();
  });
}
