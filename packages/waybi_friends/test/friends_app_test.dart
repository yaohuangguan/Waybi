import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waybi_friends/waybi_friends.dart';

void main() {
  final start = DateTime(2026, 12, 19, 10);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<GameController> travelling(WidgetTester tester, Widget app) async {
    final controller = GameController(clock: () => start, saveKey: 'store');
    await tester.pumpWidget(
      app is WaybiFriendsApp
          ? WaybiFriendsApp(controller: controller)
          : MaterialApp(home: GameShell(controller: controller)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await controller.startJourney();
    await tester.pump();
    return controller;
  }

  testWidgets('the store app hides the prototype Bring home shortcut', (
    tester,
  ) async {
    final controller = await travelling(tester, const WaybiFriendsApp());
    expect(controller.state.activeJourney, isNotNull);
    expect(find.text('Bring home'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Journal'), findsOneWidget);
    expect(find.text('Bag'), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'Waybi & Friends');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the prototype shell keeps its Bring home shortcut', (
    tester,
  ) async {
    await travelling(tester, const SizedBox());
    expect(find.text('Bring home'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
