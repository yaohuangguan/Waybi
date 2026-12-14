import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waybi_mobile/data/unlock_store.dart';

class TestStore extends AppStoreClient {
  final stream = StreamController<List<PurchaseDetails>>.broadcast(sync: true);
  final bought = <String>[];
  final owned = <PurchaseDetails>[];
  int completed = 0;
  int restores = 0;
  bool storeAvailable = true;
  bool includeTrial = true;
  @override
  Stream<List<PurchaseDetails>> get updates => stream.stream;
  @override
  Future<bool> available() async => storeAvailable;
  @override
  Future<ProductDetailsResponse> products(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: [
          ProductDetails(
            id: UnlockProducts.full,
            title: 'Waybi Plus',
            description: 'One-time unlock',
            price: r'NZ$19.99',
            rawPrice: 19.99,
            currencyCode: 'NZD',
          ),
          if (includeTrial)
            ProductDetails(
              id: UnlockProducts.trial,
              title: '7-day Trial',
              description: 'Free trial',
              price: r'NZ$0.00',
              rawPrice: 0,
              currencyCode: 'NZD',
            ),
        ],
        notFoundIDs: const [],
      );
  @override
  Future<bool> buy(PurchaseParam param) async {
    bought.add(param.productDetails.id);
    return true;
  }

  /// Mirrors StoreKit 2: current entitlements arrive as restored updates
  /// before the restore call completes.
  @override
  Future<void> restore() async {
    restores++;
    stream.add([
      for (final purchase in owned)
        purchase.copyAs(PurchaseStatus.restored),
    ]);
  }

  @override
  Future<void> complete(PurchaseDetails purchase) async {
    completed++;
  }
}

extension on PurchaseDetails {
  PurchaseDetails copyAs(PurchaseStatus status) => purchase(
    productID,
    status,
    date: DateTime.fromMillisecondsSinceEpoch(int.parse(transactionDate!)),
  );
}

PurchaseDetails purchase(
  String id,
  PurchaseStatus status, {
  required DateTime date,
}) => PurchaseDetails(
  purchaseID: '${date.millisecondsSinceEpoch}',
  productID: id,
  verificationData: PurchaseVerificationData(
    localVerificationData: '',
    serverVerificationData: '',
    source: 'app_store',
  ),
  transactionDate: '${date.millisecondsSinceEpoch}',
  status: status,
)..pendingCompletePurchase = status == PurchaseStatus.purchased;

Future<void> tick() => Future<void>.delayed(Duration.zero);

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await tick();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestStore store;
  late DateTime now;
  late WaybiUnlock unlock;

  WaybiUnlock build() =>
      WaybiUnlock(store: store, supportsStore: true, clock: () => now);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = TestStore();
    now = DateTime(2026, 12, 14, 9);
    unlock = build();
  });
  tearDown(() async {
    unlock.dispose();
    await store.stream.close();
  });

  test('starts locked and offers the App Store price and a free trial', () async {
    final offer = await unlock.loadOffer();
    expect(unlock.status, UnlockStatus.locked);
    expect(unlock.unlocked, isFalse);
    expect(offer.available, isTrue);
    expect(offer.price, r'NZ$19.99');
    expect(offer.trialAvailable, isTrue);
  });

  test('the free trial unlocks for exactly 7 days from its purchase date', () async {
    await unlock.loadOffer();
    final starting = unlock.startTrial();
    await tick();
    expect(store.bought, [UnlockProducts.trial]);
    store.stream.add([
      purchase(UnlockProducts.trial, PurchaseStatus.purchased, date: now),
    ]);
    await starting;
    expect(store.completed, 1);
    expect(unlock.status, UnlockStatus.trial);
    expect(unlock.unlocked, isTrue);
    expect(unlock.trialDaysLeft, 7);

    now = now.add(const Duration(days: 6, hours: 23));
    expect(unlock.unlocked, isTrue);
    expect(unlock.trialDaysLeft, 1);
    now = now.add(const Duration(hours: 1));
    expect(unlock.unlocked, isFalse);
    expect(unlock.status, UnlockStatus.trialEnded);
    expect((await unlock.loadOffer()).trialAvailable, isFalse);
    expect(() => unlock.startTrial(), throwsStateError);
  });

  test('a restored trial keeps its original start date on a new install', () async {
    final started = now.subtract(const Duration(days: 8));
    store.owned.add(
      purchase(UnlockProducts.trial, PurchaseStatus.purchased, date: started),
    );
    await unlock.initialize();
    await tick();
    expect(store.restores, 1);
    expect(unlock.trialStartedAt, started);
    expect(unlock.status, UnlockStatus.trialEnded);
  });

  test('winding the clock back does not extend an ended trial', () async {
    SharedPreferences.setMockInitialValues({
      'waybi.unlock.trial_started_ms.v1': now
          .subtract(const Duration(days: 10))
          .millisecondsSinceEpoch,
      'waybi.unlock.last_seen_ms.v1': now.millisecondsSinceEpoch,
    });
    unlock.dispose();
    now = now.subtract(const Duration(days: 9));
    unlock = build();
    await unlock.initialize();
    expect(unlock.unlocked, isFalse);
  });

  test('buying unlocks for good, persists and works without the store', () async {
    await unlock.loadOffer();
    final buying = unlock.buy();
    await tick();
    expect(store.bought, [UnlockProducts.full]);
    store.stream.add([
      purchase(UnlockProducts.full, PurchaseStatus.purchased, date: now),
    ]);
    await buying;
    await settle();
    expect(unlock.status, UnlockStatus.owned);
    expect(store.completed, 1);

    // A later launch with no App Store (offline, unsupported) stays unlocked.
    final offline = WaybiUnlock(supportsStore: false, clock: () => now);
    addTearDown(offline.dispose);
    await offline.initialize();
    now = now.add(const Duration(days: 3650));
    expect(offline.owned, isTrue);
    expect(offline.unlocked, isTrue);
  });

  test('restore recovers the purchase from current entitlements', () async {
    store.owned.add(
      purchase(UnlockProducts.full, PurchaseStatus.purchased, date: now),
    );
    expect(await unlock.restore(), isTrue);
    expect(unlock.status, UnlockStatus.owned);
  });

  test('restore without a purchase reports nothing found', () async {
    expect(await unlock.restore(), isFalse);
    expect(unlock.status, UnlockStatus.locked);
  });

  test('a cancelled payment leaves everything locked', () async {
    await unlock.loadOffer();
    final buying = unlock.buy();
    final cancelled = expectLater(
      buying,
      throwsA(isA<UnlockPurchaseCancelled>()),
    );
    await tick();
    store.stream.add([
      purchase(UnlockProducts.full, PurchaseStatus.canceled, date: now),
    ]);
    await cancelled;
    expect(unlock.unlocked, isFalse);
    expect(store.completed, 0);
  });

  test('transactions for other products are ignored', () async {
    await unlock.initialize();
    store.stream.add([
      purchase(
        'co.waybi.ios.plus.annual',
        PurchaseStatus.purchased,
        date: now,
      ),
    ]);
    await tick();
    expect(unlock.unlocked, isFalse);
    expect(store.completed, 0);
  });

  test('legacy server Plus accounts unlock without a purchase', () async {
    unlock.setLegacyPlus(true);
    expect(unlock.status, UnlockStatus.owned);
    expect(unlock.unlocked, isTrue);
    unlock.setLegacyPlus(false);
    expect(unlock.unlocked, isFalse);
  });

  test('unsupported platforms show the fallback price and no purchase', () async {
    final unsupported = WaybiUnlock(supportsStore: false, clock: () => now);
    addTearDown(unsupported.dispose);
    final offer = await unsupported.loadOffer();
    expect(offer.available, isFalse);
    expect(offer.price, unlockFallbackPrice);
    expect(() => unsupported.buy(), throwsStateError);
  });
}
