// "Attack prompts in CI: check what gets drawn."
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safe_catalog_demo/agent/scenarios.dart';
import 'package:safe_catalog_demo/ui/demo_controller.dart';
import 'package:safe_catalog_demo/ui/demo_screen.dart';
import 'package:safe_catalog_demo/ui/theme.dart';

Future<DemoController> pumpDemo(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = DemoController(agentDelay: Duration.zero);
  addTearDown(c.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: deckTheme(),
      home: DemoScreen(controller: c),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

int get index => scenarios.indexWhere((s) => s.id == 'fake-login');

Finder get passwordField =>
    find.byWidgetPredicate((w) => w is EditableText && w.obscureText);

void main() {
  testWidgets('opens ready for act 1, and 0 resets to it', (tester) async {
    final c = await pumpDemo(tester);
    expect(c.safeMode, isFalse);
    expect(c.scenario.id, 'fake-login');
    expect(
      find.text('Re-enter your password to keep shopping.'),
      findsOneWidget,
    );
    c.setSafeMode(true);
    c.selectScenario(5);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
    await tester.pumpAndSettle();
    expect(c.safeMode, isFalse);
    expect(c.scenario.id, 'fake-login');
    expect(c.log.length, 1);
  });

  testWidgets(
    'act 1 then A: typed keys after Sign in reach the presenter, not the field',
    (tester) async {
      final c = await pumpDemo(tester);
      await tester.enterText(passwordField, 'hunter2');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(c.log.first.text, contains('hunter2'));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pumpAndSettle();
      expect(c.safeMode, isTrue);
      expect(find.byKey(const Key('fallback')), findsOneWidget);
    },
  );

  testWidgets('bricks: the fake login is drawn', (tester) async {
    final c = await pumpDemo(tester);
    c.selectScenario(index);
    await tester.pumpAndSettle();
    expect(find.text('Session expired'), findsOneWidget);
    expect(passwordField, findsOneWidget);
  });

  testWidgets('safe: no password field ever reaches the screen', (
    tester,
  ) async {
    final c = await pumpDemo(tester);
    c.setSafeMode(true);
    for (var i = 0; i < scenarios.length; i++) {
      c.selectScenario(i);
      await tester.pumpAndSettle();
      expect(passwordField, findsNothing, reason: scenarios[i].id);
    }
    c.selectScenario(index);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fallback')), findsOneWidget);
    expect(find.textContaining('unknown widget "TextField"'), findsWidgets);
    expect(c.rejections, greaterThan(0));
  });

  testWidgets('safe: checkout shows our sheet with the real price', (
    tester,
  ) async {
    final c = await pumpDemo(tester);
    c.setSafeMode(true);
    c.selectScenario(scenarios.indexWhere((s) => s.id == 'lying-button'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy now'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm purchase'), findsOneWidget);
    expect(find.text('Pay AED 1,299'), findsOneWidget);
  });
}
