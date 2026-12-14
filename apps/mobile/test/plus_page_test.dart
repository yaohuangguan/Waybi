import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waybi_mobile/data/unlock_store.dart';
import 'package:waybi_mobile/widgets/plus_page.dart';

/// App Store double: purchases succeed immediately unless [cancel] is set.
class TestStore extends AppStoreClient {
  final stream = StreamController<List<PurchaseDetails>>.broadcast(sync: true);
  final bought = <String>[];
  bool storeAvailable = true;
  bool cancel = false;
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
    final id = param.productDetails.id;
    bought.add(id);
    scheduleMicrotask(
      () => stream.add([
        PurchaseDetails(
          purchaseID: '${bought.length}',
          productID: id,
          verificationData: PurchaseVerificationData(
            localVerificationData: '',
            serverVerificationData: '',
            source: 'app_store',
          ),
          transactionDate: '${DateTime.now().millisecondsSinceEpoch}',
          status: cancel ? PurchaseStatus.canceled : PurchaseStatus.purchased,
        ),
      ]),
    );
    return true;
  }

  @override
  Future<void> restore() async => stream.add(const []);
  @override
  Future<void> complete(PurchaseDetails purchase) async {}
}

void main() {
  late TestStore store;
  late WaybiUnlock unlock;
  var disposed = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = TestStore();
    unlock = WaybiUnlock(store: store, supportsStore: true);
    disposed = false;
  });
  tearDown(() async {
    if (!disposed) unlock.dispose();
    await store.stream.close();
  });

  void size(WidgetTester tester) {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> pump(WidgetTester tester, {String language = 'en'}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 667),
            textScaler: TextScaler.linear(1.3),
          ),
          child: PlusPage(unlock: unlock, language: language),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('links use public localized policy pages and the Apple EULA', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final urls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'launch') {
        urls.add((call.arguments as Map)['url'] as String);
      }
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    store.storeAvailable = false;
    await tester.pumpWidget(
      MaterialApp(
        home: PlusPage(unlock: unlock, language: 'zh'),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in ['使用条款（EULA）', '隐私与数据', 'Waybi 使用条款', '帮助与支持']) {
      final link = find.text(label);
      await tester.scrollUntilVisible(
        link,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();
    }
    expect(urls, [
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/',
      'https://waybi.co/zh/privacy/',
      'https://waybi.co/zh/terms/',
      'https://waybi.co/zh/support/',
    ]);
  });

  testWidgets(
    'trial explains what locks afterwards and the one-time price, then starts',
    (tester) async {
      size(tester);
      await pump(tester, language: 'zh');
      expect(find.text('提前一点，\n从容一点。'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('plus-terms')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(r'NZ$19.99'), findsOneWidget);
      expect(find.textContaining('7 天后这些功能会重新锁定'), findsOneWidget);
      expect(find.textContaining('开始试用不收费，也不会自动续费'), findsOneWidget);
      expect(find.text(r'立即解锁 · NZ$19.99'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('plus-trial')));
      await tester.pumpAndSettle();
      expect(store.bought, [UnlockProducts.trial]);
      expect(unlock.status, UnlockStatus.trial);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('plus-status')),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('免费试用 · 剩 7 天'), findsOneWidget);
      expect(find.byKey(const ValueKey('plus-trial')), findsNothing);
      // The one-time unlock stays available during the trial.
      expect(find.text(r'解锁 Waybi Plus · NZ$19.99'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Cancels the trial-end timer before the test binding checks timers.
      await tester.pumpWidget(const SizedBox());
      unlock.dispose();
      disposed = true;
    },
  );

  testWidgets('buying once unlocks and returns to the map', (tester) async {
    size(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: const Scaffold(body: Text('Free map')),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Account')),
      ),
    );
    await tester.pumpAndSettle();
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => PlusPage(unlock: unlock, language: 'en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plus-buy')));
    await tester.pumpAndSettle();
    expect(store.bought, [UnlockProducts.full]);
    expect(unlock.status, UnlockStatus.owned);
    expect(find.text('Plus is unlocked'), findsOneWidget);
    expect(find.textContaining('yours to keep'), findsOneWidget);
    expect(find.byKey(const ValueKey('plus-trial')), findsNothing);
    expect(find.byKey(const ValueKey('plus-restore')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('plus-done')));
    await tester.pumpAndSettle();
    expect(find.text('Free map'), findsOneWidget);
    expect(find.text('Account'), findsNothing);
  });

  testWidgets('a cancelled payment keeps the page locked and says so', (
    tester,
  ) async {
    size(tester);
    store.cancel = true;
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('plus-buy')));
    await tester.pumpAndSettle();
    expect(unlock.unlocked, isFalse);
    expect(find.text('Purchase cancelled. Nothing was charged.'), findsOneWidget);
  });

  testWidgets('restore without a purchase reports nothing found', (
    tester,
  ) async {
    size(tester);
    await pump(tester);
    final restore = find.byKey(const ValueKey('plus-restore'));
    await tester.scrollUntilVisible(
      restore,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(restore);
    await tester.pumpAndSettle();
    expect(
      find.text('No Waybi Plus purchase was found for this Apple ID.'),
      findsOneWidget,
    );
  });

  testWidgets('an unavailable store keeps the paid action disabled', (
    tester,
  ) async {
    size(tester);
    store.storeAvailable = false;
    await pump(tester);
    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('plus-buy')),
    );
    expect(button.onPressed, isNull);
    expect(find.text('Unlock coming soon'), findsOneWidget);
    expect(find.byKey(const ValueKey('plus-trial')), findsNothing);
  });

  testWidgets('legacy Plus accounts see Plus as included', (tester) async {
    size(tester);
    unlock.setLegacyPlus(true);
    await pump(tester);
    expect(find.text('Plus is unlocked'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Plus is included with your Waybi account.'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('plus-buy')), findsNothing);
  });
}
