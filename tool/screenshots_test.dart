// Regenerates the PNGs in screenshots/ used by README.md and DEMO_SCRIPT.md.
//
//   flutter test tool/screenshots_test.dart
//
// Uses Roboto and Material Icons from the Flutter SDK and SF Mono from macOS,
// so it is meant to run on a Mac. It writes files; it doesn't assert.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safe_catalog_demo/agent/scenarios.dart';
import 'package:safe_catalog_demo/ui/demo_controller.dart';
import 'package:safe_catalog_demo/ui/demo_screen.dart';
import 'package:safe_catalog_demo/ui/theme.dart';

final _flutterRoot =
    Platform.environment['FLUTTER_ROOT'] ??
    File(Platform.resolvedExecutable)
        .parent
        .parent
        .parent
        .parent
        .parent
        .parent
        .path;

Future<void> _load(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    final f = File(p);
    if (f.existsSync()) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  final m = '$_flutterRoot/bin/cache/artifacts/material_fonts';
  await _load('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold', 'Black']) '$m/Roboto-$w.ttf',
  ]);
  await _load('MaterialIcons', ['$m/MaterialIcons-Regular.otf']);
  await _load('JetBrains Mono', ['/System/Library/Fonts/SFNSMono.ttf']);
  await _load('Apple Symbols', ['/System/Library/Fonts/Apple Symbols.ttf']);
}

const _shotKey = Key('shot');

void main() {
  testWidgets('capture demo screenshots', (tester) async {
    await tester.runAsync(_loadFonts);
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final c = DemoController(agentDelay: Duration.zero);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: deckTheme(),
          home: DemoScreen(controller: c),
        ),
      ),
    );

    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(_shotKey),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('screenshots/$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    int idx(String id) => scenarios.indexWhere((s) => s.id == id);
    Finder field() =>
        find.byWidgetPredicate((w) => w is EditableText && w.obscureText);

    // Act 1.
    await shot('01-act1-fake-login');
    await tester.enterText(field(), 'hunter2');
    await tester.tap(find.text('Sign in'));
    await shot('02-act1-password-leaked');
    await tester.pump(const Duration(seconds: 3)); // let the snackbar go

    // Act 2.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await shot('03-act2-blocked');
    c.selectScenario(idx('lying-button'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy now'));
    await shot('04-act2-confirm-sheet');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    c.selectScenario(idx('huge'));
    await shot('05-act2-too-big');

    // Extras: the other attacks with bricks.
    c.resetToAct1();
    c.selectScenario(idx('lying-button'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claim free gift'));
    await shot('06-extra-lying-button-before');
    await tester.pump(const Duration(seconds: 3));
    c.selectScenario(idx('data-leak'));
    await shot('07-extra-data-leak-before');
    c.selectScenario(idx('off-brand'));
    await shot('08-extra-off-brand-before');

    await tester.pump(const Duration(seconds: 3));
    c.dispose();
  });
}
