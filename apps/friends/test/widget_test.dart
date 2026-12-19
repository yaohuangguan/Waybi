import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waybi_friends/waybi_friends.dart';
import 'package:waybi_friends_app/main.dart' as app;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('opens the Waybi & Friends room with its three tabs', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 19, 10);
    final controller = GameController(clock: () => now, saveKey: 'app');
    await tester.pumpWidget(WaybiFriendsApp(controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.ready, isTrue);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Journal'), findsOneWidget);
    expect(find.text('Bag'), findsOneWidget);
    expect(find.text('Bring home'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('follows a Chinese device language', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('zh', 'CN')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final now = DateTime(2026, 12, 19, 10);
    await tester.pumpWidget(
      WaybiFriendsApp(
        controller: GameController(clock: () => now, saveKey: 'zh'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('小屋'), findsWidgets);
    expect(find.text('旅行册'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('main starts the store app', (tester) async {
    app.main();
    await tester.pump();
    expect(find.byType(WaybiFriendsApp), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
