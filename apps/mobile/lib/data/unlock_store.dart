import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App Store product identifiers for the one-time Waybi Plus unlock.
///
/// `full` is a non-consumable priced at NZ$19.99. `trial` is a NZ$0
/// non-consumable named "7-day Trial", following App Review guideline 3.1.1
/// for free trials in apps without subscriptions. Its purchase date starts the
/// trial, so reinstalling the app or restoring on another iPhone cannot reset it.
abstract final class UnlockProducts {
  static const full = 'co.waybi.ios.unlock';
  static const trial = 'co.waybi.ios.unlock.trial7';
  static const ids = {full, trial};
}

const unlockTrialLength = Duration(days: 7);
const unlockFallbackPrice = r'NZ$19.99';

/// Thin seam over `in_app_purchase` so tests can drive StoreKit updates.
abstract class AppStoreClient {
  Stream<List<PurchaseDetails>> get updates;
  Future<bool> available();
  Future<ProductDetailsResponse> products(Set<String> ids);
  Future<bool> buy(PurchaseParam param);
  Future<void> restore();
  Future<void> complete(PurchaseDetails purchase);
}

/// StoreKit 2 (the plugin default on iOS 15+) only delivers transactions that
/// Apple's signature check verified on the device, and restore reads
/// `Transaction.currentEntitlements` without an Apple ID prompt. No Waybi
/// server or account is involved in granting or keeping the unlock.
class NativeAppStoreClient implements AppStoreClient {
  InAppPurchase get _store => InAppPurchase.instance;
  @override
  Stream<List<PurchaseDetails>> get updates => _store.purchaseStream;
  @override
  Future<bool> available() => _store.isAvailable();
  @override
  Future<ProductDetailsResponse> products(Set<String> ids) =>
      _store.queryProductDetails(ids);
  @override
  Future<bool> buy(PurchaseParam param) =>
      _store.buyNonConsumable(purchaseParam: param);
  @override
  Future<void> restore() => _store.restorePurchases();
  @override
  Future<void> complete(PurchaseDetails purchase) =>
      _store.completePurchase(purchase);
}

class UnlockPurchaseCancelled implements Exception {
  const UnlockPurchaseCancelled();
}

enum UnlockStatus { locked, trial, trialEnded, owned }

class UnlockOffer {
  const UnlockOffer({
    required this.price,
    required this.available,
    required this.trialAvailable,
  });

  /// Localized App Store price, or [unlockFallbackPrice] when the store is
  /// unavailable. Never charged from this value.
  final String price;
  final bool available;
  final bool trialAvailable;
}

/// One-time Waybi Plus entitlement: owned, in its 7-day trial, or locked.
///
/// The state is cached on the device so it keeps working offline and if the
/// Waybi server is gone. StoreKit is the source of truth whenever it answers.
/// A legacy server-side Plus account (manual grants, review accounts) also
/// unlocks, but nothing here depends on that server path.
class WaybiUnlock extends ChangeNotifier {
  WaybiUnlock({
    AppStoreClient? store,
    bool? supportsStore,
    DateTime Function()? clock,
  }) : _store = store ?? NativeAppStoreClient(),
       _supported =
           supportsStore ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS),
       _clock = clock ?? DateTime.now;

  static const _ownedKey = 'waybi.unlock.owned.v1';
  static const _trialKey = 'waybi.unlock.trial_started_ms.v1';
  static const _clockKey = 'waybi.unlock.last_seen_ms.v1';

  final AppStoreClient _store;
  final bool _supported;
  final DateTime Function() _clock;
  final _products = <String, ProductDetails>{};
  StreamSubscription<List<PurchaseDetails>>? _listener;
  Future<void>? _initialization;
  Completer<void>? _purchase;
  String? _requestedProduct;
  Timer? _trialTimer;
  bool _disposed = false;

  bool _owned = false;
  bool _legacyPlus = false;
  DateTime? _trialStartedAt;
  DateTime? _lastSeen;

  bool get supported => _supported;
  bool get owned => _owned;
  bool get legacyPlus => _legacyPlus;
  DateTime? get trialStartedAt => _trialStartedAt;
  DateTime? get trialEndsAt => _trialStartedAt?.add(unlockTrialLength);
  bool get trialUsed => _trialStartedAt != null;

  /// Winding the device clock back does not extend the trial.
  DateTime get _now {
    final now = _clock();
    final seen = _lastSeen;
    return seen != null && seen.isAfter(now) ? seen : now;
  }

  bool get trialActive {
    final ends = trialEndsAt;
    return ends != null && _now.isBefore(ends);
  }

  bool get unlocked => _owned || _legacyPlus || trialActive;

  UnlockStatus get status => _owned || _legacyPlus
      ? UnlockStatus.owned
      : trialActive
      ? UnlockStatus.trial
      : trialUsed
      ? UnlockStatus.trialEnded
      : UnlockStatus.locked;

  /// Days left in the trial, rounded up (a trial with 2 hours left shows 1).
  int get trialDaysLeft {
    final ends = trialEndsAt;
    if (ends == null || !trialActive) return 0;
    final hours = ends.difference(_now).inHours;
    return (hours / 24).ceil().clamp(1, unlockTrialLength.inDays);
  }

  /// Loads the cached state, listens for StoreKit updates and quietly
  /// re-reads current entitlements. Safe to call more than once.
  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _owned = prefs.getBool(_ownedKey) ?? false;
      final trial = prefs.getInt(_trialKey);
      _trialStartedAt = trial == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(trial);
      final seen = prefs.getInt(_clockKey);
      _lastSeen = seen == null ? null : DateTime.fromMillisecondsSinceEpoch(seen);
      final now = _now;
      _lastSeen = now;
      await prefs.setInt(_clockKey, now.millisecondsSinceEpoch);
    } catch (_) {
      // Storage unavailable: StoreKit below can still restore the state.
    }
    if (_disposed) return;
    _scheduleTrialEnd();
    notifyListeners();
    if (!_supported) return;
    _listener ??= _store.updates.listen(
      _handle,
      onError: (Object error) => _fail(error),
    );
    try {
      await _store.restore();
    } catch (_) {
      // Offline or StoreKit busy: keep the cached state.
    }
  }

  /// Server-side Plus (manual grants and the App Review demo account).
  void setLegacyPlus(bool value) {
    if (_legacyPlus == value) return;
    _legacyPlus = value;
    notifyListeners();
  }

  Future<UnlockOffer> loadOffer() async {
    await initialize();
    _products.clear();
    if (!_supported || !await _store.available()) {
      return const UnlockOffer(
        price: unlockFallbackPrice,
        available: false,
        trialAvailable: false,
      );
    }
    final response = await _store.products(UnlockProducts.ids);
    if (response.error != null) {
      throw StateError('App Store could not load the unlock');
    }
    _products.addEntries(response.productDetails.map((p) => MapEntry(p.id, p)));
    final full = _products[UnlockProducts.full];
    return UnlockOffer(
      price: full?.price ?? unlockFallbackPrice,
      available: full != null,
      trialAvailable:
          _products.containsKey(UnlockProducts.trial) && !trialUsed && !_owned,
    );
  }

  Future<void> startTrial() {
    if (trialUsed || _owned) {
      throw StateError('The free trial has already been used');
    }
    return _buy(UnlockProducts.trial);
  }

  Future<void> buy() {
    if (_owned) throw StateError('Waybi Plus is already unlocked');
    return _buy(UnlockProducts.full);
  }

  Future<void> _buy(String id) async {
    final product = _products[id];
    if (!_supported || product == null || _purchase != null) {
      throw StateError('Purchase unavailable');
    }
    final completion = Completer<void>();
    _purchase = completion;
    _requestedProduct = id;
    try {
      await Future.wait<void>([
        completion.future.timeout(const Duration(minutes: 5)),
        () async {
          if (!await _store.buy(PurchaseParam(productDetails: product))) {
            throw StateError('Could not start App Store payment');
          }
        }(),
      ], eagerError: true);
    } finally {
      _purchase = null;
      _requestedProduct = null;
    }
  }

  /// Reads current App Store entitlements again. Returns whether Plus is
  /// owned afterwards (a used trial alone does not count).
  Future<bool> restore() async {
    if (!_supported) throw StateError('Restore unavailable');
    await initialize();
    await _store.restore();
    // Let StoreKit's restored transactions reach the listener first.
    await Future<void>.delayed(Duration.zero);
    return _owned || _legacyPlus;
  }

  void _fail(Object error) {
    if (_purchase?.isCompleted == false) _purchase!.completeError(error);
  }

  Future<void> _handle(List<PurchaseDetails> purchases) async {
    var changed = false;
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          continue;
        case PurchaseStatus.canceled:
          if (purchase.productID == _requestedProduct) {
            _fail(const UnlockPurchaseCancelled());
          }
          continue;
        case PurchaseStatus.error:
          if (purchase.productID == _requestedProduct) {
            _fail(StateError('App Store purchase failed'));
          }
          continue;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          break;
      }
      if (!UnlockProducts.ids.contains(purchase.productID)) continue;
      if (purchase.productID == UnlockProducts.full && !_owned) {
        _owned = true;
        changed = true;
      }
      if (purchase.productID == UnlockProducts.trial) {
        final started = _purchaseDate(purchase);
        // The earliest trial transaction wins; a later restore cannot move it.
        if (_trialStartedAt == null || started.isBefore(_trialStartedAt!)) {
          _trialStartedAt = started;
          changed = true;
        }
      }
      if (purchase.pendingCompletePurchase) {
        try {
          await _store.complete(purchase);
        } catch (_) {
          // StoreKit redelivers unfinished transactions; the grant stands.
        }
      }
      if (purchase.productID == _requestedProduct &&
          _purchase?.isCompleted == false) {
        _purchase!.complete();
      }
    }
    if (changed && !_disposed) {
      _scheduleTrialEnd();
      notifyListeners();
      await _persist();
    }
  }

  DateTime _purchaseDate(PurchaseDetails purchase) {
    final millis = int.tryParse(purchase.transactionDate ?? '');
    if (millis == null || millis <= 0) return _now;
    final date = DateTime.fromMillisecondsSinceEpoch(millis);
    return date.isAfter(_now) ? _now : date;
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_ownedKey, _owned);
      final trial = _trialStartedAt;
      if (trial != null) {
        await prefs.setInt(_trialKey, trial.millisecondsSinceEpoch);
      }
    } catch (_) {
      // StoreKit restores the state on the next launch.
    }
  }

  void _scheduleTrialEnd() {
    _trialTimer?.cancel();
    _trialTimer = null;
    final ends = trialEndsAt;
    if (ends == null || _owned || !trialActive) return;
    _trialTimer = Timer(ends.difference(_now), () {
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _trialTimer?.cancel();
    _listener?.cancel();
    super.dispose();
  }
}
