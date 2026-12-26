import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ythread/app.dart';
import 'package:ythread/directions/block/block_style.dart';
import 'package:ythread/directions/strand/strand_style.dart';
import 'package:ythread/prototype/review_home.dart';

Future<void> _loadFonts() async {
  for (final (family, path) in [
    ('AtkinsonNext', 'atkinson_hyperlegible_next/AtkinsonHyperlegibleNext'),
    ('MonaSans', 'mona_sans/MonaSans'),
  ]) {
    await (FontLoader(
      family,
    )..addFont(rootBundle.load('assets/fonts/$path.ttf'))).load();
  }
}

Future<void> _open(
  WidgetTester t,
  String route, {
  Size size = const Size(412, 915),
  double text = 1,
  Brightness brightness = Brightness.light,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = const FakeViewPadding(top: 48, bottom: 24);
  t.view.viewPadding = const FakeViewPadding(top: 48, bottom: 24);
  t.platformDispatcher.textScaleFactorTestValue = text;
  t.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(PrototypeApp(initialRoute: route));
  await t.pump(const Duration(milliseconds: 800));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  setUpAll(_loadFonts);

  for (final d in ['a', 'b']) {
    for (final (route, _) in ReviewHome.screens) {
      testWidgets('$d/$route fits small, large and enlarged-text screens', (
        t,
      ) async {
        for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
          debugDefaultTargetPlatformOverride = platform;
          for (final (size, text) in [
            (const Size(412, 915), 1.0),
            (const Size(360, 640), 1.0),
            (const Size(360, 740), 1.6),
            (const Size(800, 1200), 1.0),
          ]) {
            await _open(t, '/$d/$route', size: size, text: text);
            expect(
              t.takeException(),
              isNull,
              reason: '$platform $size text x$text',
            );
            await t.pumpWidget(const SizedBox());
          }
        }
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('$d: capturing a thought keeps the active step', (t) async {
      const step = 'Find the old passport in the blue folder';
      await _open(t, '/$d/focus');
      expect(find.text(step), findsWidgets);
      await t.tap(
        d == 'a'
            ? find.text('Capture')
            : find.bySemanticsLabel('Capture a thought').hitTestable().last,
      );
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Call the bank');
      await t.tap(find.text('Keep it'));
      await t.pumpAndSettle();
      expect(find.text(step), findsWidgets);
      expect(find.textContaining('1 thought kept'), findsOneWidget);
    });

    testWidgets('$d: tap targets are large enough and labelled', (t) async {
      final handle = t.ensureSemantics();
      for (final route in ['today', 'focus', 'agenda', 'inbox', 'settings']) {
        await _open(t, '/$d/$route');
        await expectLater(
          t,
          meetsGuideline(androidTapTargetGuideline),
          reason: route,
        );
        await expectLater(
          t,
          meetsGuideline(labeledTapTargetGuideline),
          reason: route,
        );
        await t.pumpWidget(const SizedBox());
      }
      handle.dispose();
    });
  }

  testWidgets('b: focus hides the screen behind it from screen readers', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    await _open(t, '/b/today');
    expect(find.bySemanticsLabel('Too much right now?'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await _open(t, '/b/focus');
    expect(find.bySemanticsLabel('Step done'), findsOneWidget);
    expect(find.bySemanticsLabel('Too much right now?'), findsNothing);
    handle.dispose();
  });

  test('text colours reach WCAG AA', () {
    final pairs = <String, (Color, Color)>{
      for (final (n, c) in [
        ('light', StrandColors.light),
        ('dark', StrandColors.dark),
      ]) ...{
        'a $n ink': (c.ink, c.ground),
        'a $n quiet': (c.quiet, c.ground),
        'a $n quiet on sheet': (c.quiet, c.raised),
        'a $n thread': (c.thread, c.ground),
        'a $n thread on wash': (c.thread, c.wash),
        'a $n branch': (c.branch, c.ground),
        'a $n button': (c.onThread, c.thread),
      },
      for (final (n, c) in [
        ('light', BlockColors.light),
        ('dark', BlockColors.dark),
      ]) ...{
        'b $n ink': (c.ink, c.ground),
        'b $n quiet': (c.quiet, c.ground),
        'b $n slip': (c.onSlip, c.slip),
        for (final (m, x) in [
          ('running', c.running),
          ('paused', c.paused),
        ]) ...{
          'b $n $m ink': (x.ink, x.fill),
          'b $n $m quiet': (x.quiet, x.fill),
          'b $n $m button': (x.onButton, x.button),
        },
      },
    };
    final low = {
      for (final e in pairs.entries)
        if (_contrast(e.value.$1, e.value.$2) < 4.5)
          e.key: _contrast(e.value.$1, e.value.$2).toStringAsFixed(2),
    };
    expect(low, isEmpty);
  });
}
