import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waybi_mobile/data/account_repository.dart';
import 'package:waybi_mobile/data/camera_repository.dart';
import 'package:waybi_mobile/domain/map_provider.dart';
import 'package:waybi_mobile/domain/safety_camera.dart';
import 'package:waybi_mobile/widgets/profile_page.dart';

CameraSnapshot _snapshot(int count, {int added = 0}) {
  final cameras = <SafetyCamera>[];
  for (var index = 0; index < count; index++) {
    final type = switch (index % 3) {
      0 => 'Spot speed',
      1 => 'Red light',
      _ => 'Average speed',
    };
    cameras.add(
      SafetyCamera(
        id: 'camera-$index',
        name: 'Camera $index',
        region: 'Auckland',
        suburb: 'CBD',
        location: 'Test Road $index',
        type: type,
        latitude: -36.85 - index * .001,
        longitude: 174.76 + index * .001,
      ),
    );
  }
  return CameraSnapshot(
    cameras: cameras,
    syncStatus: 'live',
    sourceUpdatedAt: DateTime.utc(2026, 10, 1),
    checkedAt: DateTime.utc(2026, 10, 2),
    fetchMode: 'reader-fallback',
    changeAdded: added,
  );
}

AccountProfile _profile(String plan) => AccountProfile(
  email: 'test@example.com',
  displayName: 'Test',
  providers: const ['password'],
  routes: const [],
  places: const [],
  reviews: const [],
  recentDestinations: const [],
  plan: plan,
);

Widget _page({
  required AccountRepository account,
  required Future<CameraSnapshot?> Function() onSync,
  Future<CameraSnapshot?> Function()? onReload,
  CameraSnapshot? initialSnapshot,
}) => MaterialApp(
  home: ProfilePage(
    account: account,
    voiceEnabled: true,
    lanesEnabled: true,
    appLanguage: 'zh',
    voiceLanguage: 'zh-CN',
    onVoiceChanged: (_) {},
    onLanesChanged: (_) {},
    onAppLanguageChanged: (_) {},
    onLanguageChanged: (_) {},
    onMapLayers: () {},
    mapProvider: MapProvider.google,
    locationMarker: LocationMarkerStyle.kiwi,
    onMapProviderChanged: (value) async => value,
    onLocationMarkerChanged: (_) {},

    notifySafetyCameras: false,
    notifyRoadIncidents: false,
    notifyCommunityReports: false,
    notifySavedRouteDisruptions: false,
    onNotifySafetyCamerasChanged: (_) {},
    onNotifyRoadIncidentsChanged: (_) {},
    onNotifyCommunityReportsChanged: (_) {},
    onNotifySavedRouteDisruptionsChanged: (_) {},
    cameraSnapshot: initialSnapshot ?? _snapshot(3),
    onSyncCameraData: onSync,
    onReloadCameraData: onReload,
  ),
);

void _compactPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  testWidgets('Plus benefits are collapsed until the user opens the card', (
    tester,
  ) async {
    _compactPhone(tester);
    final account = AccountRepository()..profile = _profile('free');
    addTearDown(account.dispose);
    await tester.pumpWidget(
      _page(account: account, onSync: () async => _snapshot(3)),
    );
    await tester.pumpAndSettle();
    final card = find.byKey(const PageStorageKey('waybi-plus-card'));
    await tester.ensureVisible(card);
    expect(find.text('免费试用 Waybi Plus').hitTestable(), findsNothing);
    expect(find.text('一次性买断 · 可免费试用 7 天'), findsOneWidget);
    await tester.tap(
      find.descendant(of: card, matching: find.text('Waybi Plus')),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('免费试用 Waybi Plus'));
    expect(find.text('免费试用 Waybi Plus').hitTestable(), findsOneWidget);
    await tester.ensureVisible(card);
    await tester.tap(
      find.descendant(of: card, matching: find.text('Waybi Plus')),
    );
    await tester.pumpAndSettle();
    expect(find.text('免费试用 Waybi Plus').hitTestable(), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Plus user can manually sync NZTA camera data', (tester) async {
    _compactPhone(tester);
    final account = AccountRepository()..profile = _profile('plus');
    addTearDown(account.dispose);
    var syncCalls = 0;

    await tester.pumpWidget(
      _page(
        account: account,
        onSync: () async {
          syncCalls++;
          return _snapshot(4, added: 1);
        },
      ),
    );
    await tester.pumpAndSettle();

    final syncButton = find.text('检查摄像头更新');
    await tester.scrollUntilVisible(
      syncButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('3 个公开固定摄像头'), findsOneWidget);
    await tester.tap(syncButton);
    await tester.pumpAndSettle();

    expect(syncCalls, 1);
    expect(find.text('4 个公开固定摄像头'), findsOneWidget);
    expect(find.text('最近变化：+1 / -0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('free user keeps automatic data but manual sync is Plus-locked', (
    tester,
  ) async {
    _compactPhone(tester);
    final account = AccountRepository()..profile = _profile('free');
    addTearDown(account.dispose);
    var syncCalls = 0;

    await tester.pumpWidget(
      _page(
        account: account,
        onSync: () async {
          syncCalls++;
          return _snapshot(4, added: 1);
        },
      ),
    );
    await tester.pumpAndSettle();

    final locked = find.text('Plus · 检查摄像头更新');
    await tester.scrollUntilVisible(
      locked,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('3 个公开固定摄像头'), findsOneWidget);
    expect(find.textContaining('后台自动更新仍然对所有用户开放'), findsOneWidget);
    final buttonFinder = find.ancestor(
      of: locked,
      matching: find.byType(FilledButton),
    );
    final button = tester.widget<FilledButton>(buttonFinder);
    expect(button.onPressed, isNull);
    expect(syncCalls, 0);
  });

  testWidgets(
    'free users reload the saved catalog without calling paid source sync',
    (tester) async {
      _compactPhone(tester);
      final account = AccountRepository()..profile = _profile('free');
      addTearDown(account.dispose);
      var reloads = 0, syncs = 0;
      await tester.pumpWidget(
        _page(
          account: account,
          onSync: () async {
            syncs++;
            return _snapshot(3);
          },
          onReload: () async {
            reloads++;
            return _snapshot(4);
          },
        ),
      );
      await tester.pumpAndSettle();
      final reload = find.text('刷新已保存的摄像头目录');
      await tester.scrollUntilVisible(
        reload,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(reload);
      await tester.pumpAndSettle();
      await tester.tap(reload);
      await tester.pumpAndSettle();
      expect(reloads, 1);
      expect(syncs, 0);
      expect(find.text('4 个公开固定摄像头'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed legacy snapshots explain saved data without a fabricated verification date',
    (tester) async {
      _compactPhone(tester);
      final account = AccountRepository()..profile = _profile('free');
      addTearDown(account.dispose);
      await tester.pumpWidget(
        _page(
          account: account,
          onSync: () async => null,
          initialSnapshot: CameraSnapshot(
            cameras: _snapshot(3).cameras,
            syncStatus: 'stale',
            sourceUpdatedAt: DateTime.utc(2026, 10, 1),
            checkedAt: DateTime.utc(2026, 10, 15),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('已保存数据'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('上次成功核验 未知'), findsOneWidget);
      expect(find.textContaining('继续使用上次已验证的摄像头目录'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
