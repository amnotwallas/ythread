import 'dart:math' show max;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ythread/app.dart';
import 'package:ythread/directions/strand/strand_arrive.dart';
import 'package:ythread/directions/strand/strand_inbox.dart';
import 'package:ythread/directions/strand/strand_live_snail.dart';
import 'package:ythread/directions/strand/strand_opening.dart';
import 'package:ythread/directions/strand/strand_snail_path.dart';
import 'package:ythread/directions/strand/strand_style.dart';
import 'package:ythread/prototype/review_home.dart';
import 'package:ythread/prototype/sample_state.dart';
import 'package:ythread/prototype/strings.dart';
import 'package:ythread/prototype/welcomed.dart';

Future<void> _loadFonts() =>
    (FontLoader('AtkinsonNext')..addFont(
          rootBundle.load(
            'assets/fonts/atkinson_hyperlegible_next/'
            'AtkinsonHyperlegibleNext.ttf',
          ),
        ))
        .load();

Future<void> _open(
  WidgetTester t,
  String route, {
  Size size = const Size(412, 915),
  double text = 1,
  Brightness brightness = Brightness.light,
  String language = 'en',
  bool welcomed = false,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = const FakeViewPadding(top: 48, bottom: 24);
  t.view.viewPadding = const FakeViewPadding(top: 48, bottom: 24);
  t.platformDispatcher.textScaleFactorTestValue = text;
  t.platformDispatcher.platformBrightnessTestValue = brightness;
  t.platformDispatcher.localesTestValue = [Locale(language)];
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(PrototypeApp(initialRoute: route, welcomed: welcomed));
  await t.pump(const Duration(milliseconds: 800));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  setUpAll(_loadFonts);

  for (final route in [
    for (final (r, _) in ReviewHome.screens) r,
    'onboarding-2',
    'onboarding-3',
  ]) {
    testWidgets('$route fits small, large and enlarged-text screens', (
      t,
    ) async {
      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        debugDefaultTargetPlatformOverride = platform;
        for (final language in ['en', 'es']) {
          for (final (size, text) in [
            (const Size(412, 915), 1.0),
            (const Size(360, 640), 1.0),
            (const Size(360, 740), 1.6),
            (const Size(800, 1200), 1.0),
          ]) {
            await _open(
              t,
              '/$route',
              size: size,
              text: text,
              language: language,
            );
            expect(
              t.takeException(),
              isNull,
              reason: '$platform $size text x$text $language',
            );
            await t.pumpWidget(const SizedBox());
          }
        }
      }
      debugDefaultTargetPlatformOverride = null;
      expect(missingStrings, isEmpty, reason: 'not in Spanish yet');
    });
  }

  testWidgets('capturing a thought keeps the active step', (t) async {
    const step = 'Find the old passport in the blue folder';
    await _open(t, '/focus');
    expect(find.text(step), findsWidgets);
    await t.tap(find.text('Capture'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Call the bank');
    await t.tap(find.text('Keep it'));
    await t.pumpAndSettle();
    expect(find.text(step), findsWidgets);
    expect(find.textContaining('1 thought kept'), findsOneWidget);
  });

  testWidgets('tap targets are large enough and labelled', (t) async {
    final handle = t.ensureSemantics();
    for (final route in [
      'today',
      'focus',
      'agenda',
      'inbox',
      'settings',
      'onboarding',
      'onboarding-3',
      'first-step',
    ]) {
      await _open(t, '/$route');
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

  testWidgets('opening the app leads to a first step of your own', (t) async {
    await _open(t, '/');
    expect(find.text('One step at a time'), findsOneWidget);
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    expect(find.text('Set distractions aside').hitTestable(), findsOneWidget);
    // The system back gesture returns to the previous page, not out of the app.
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('One step at a time').hitTestable(), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Take my first step'));
    await t.pumpAndSettle();

    // An empty step is not accepted.
    await t.tap(find.text('Start'));
    await t.pumpAndSettle();
    expect(find.text('What is your first step?'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Open the sewing box');
    await t.tap(find.text('Start'));
    await t.pumpAndSettle();
    expect(find.text('Open the sewing box'), findsOneWidget);
    expect(find.text('Step done'), findsOneWidget);
    expect(find.text('Renew passport'), findsNothing);
  });

  testWidgets('skipping and going back from the first step', (t) async {
    await _open(t, '/onboarding');
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(find.text('What is your first step?').hitTestable(), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('One step at a time').hitTestable(), findsOneWidget);
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    expect(find.text('Resume'), findsOneWidget);
  });

  testWidgets('the first step stays usable above the keyboard', (t) async {
    for (final size in [const Size(412, 915), const Size(360, 740)]) {
      await _open(t, '/first-step', size: size);
      t.view.viewInsets = const FakeViewPadding(bottom: 320);
      await t.pumpAndSettle();
      final button = t.getRect(find.text('Start'));
      expect(button.bottom, lessThan(size.height - 320), reason: '$size');
      expect(t.getRect(find.byType(TextField)).top, greaterThan(48));
      t.view.viewInsets = FakeViewPadding.zero;
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the language follows the device until one is chosen', (t) async {
    await _open(t, '/', language: 'es');
    expect(find.text('Un paso a la vez'), findsOneWidget);
    await t.tap(find.text('Español'));
    await t.pumpAndSettle();
    await t.tap(find.text('English'));
    await t.pumpAndSettle();
    expect(find.text('One step at a time'), findsOneWidget);

    // The choice covers the rest of the app and can be undone in Settings.
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Settings'));
    await t.pumpAndSettle();
    await t.tap(find.text('Language'));
    await t.pumpAndSettle();
    await t.tap(find.text('Same as device'));
    await t.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
    await t.pumpWidget(const SizedBox());

    // Languages without a translation fall back to English.
    await _open(t, '/onboarding', language: 'fr');
    expect(find.text('One step at a time'), findsOneWidget);
  });

  testWidgets('the bottom piece keeps its place, and stays out of Settings', (
    t,
  ) async {
    final capture = find.bySemanticsLabel('Capture a thought');
    final places = <Rect>{};
    for (final route in ['today', 'agenda', 'inbox']) {
      await _open(t, '/$route');
      places.add(t.getRect(capture.hitTestable().last));
      await t.pumpWidget(const SizedBox());
    }
    expect(places, hasLength(1));
    await _open(t, '/settings');
    expect(capture.hitTestable(), findsNothing);
    expect(find.text('Paused').hitTestable(), findsNothing);
  });

  testWidgets('the bottom piece moves between places and leads back to Today', (
    t,
  ) async {
    await _open(t, '/today');
    await t.tap(find.text('Inbox'));
    await t.pumpAndSettle();
    expect(find.text('Reply to Ana about Saturday'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Capture a thought'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Call the bank');
    await t.tap(find.text('Keep it'));
    await t.pumpAndSettle();
    expect(find.text('Call the bank').hitTestable(), findsOneWidget);
    await t.tap(find.text('Paused'));
    await t.pumpAndSettle();
    expect(find.text('Step done'), findsOneWidget);
  });

  group('going from one place to another', () {
    Finder painted(Type painter) => find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter.runtimeType == painter,
    );
    final shell = painted(ShellFlightPainter);

    testWidgets('finds each place as it was left', (t) async {
      await _open(t, '/agenda');
      await t.tap(find.text('Someday'));
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView), const Offset(0, -150));
      await t.pumpAndSettle();
      final row = find.text('Learn to sharpen kitchen knives');
      final at = t.getTopLeft(row);

      await t.tap(find.text('Inbox'));
      await t.pumpAndSettle();
      expect(row, findsNothing);
      await t.tap(find.text('Agenda').last);
      await t.pumpAndSettle();
      expect(t.getTopLeft(row), at);

      // Tapping the place you are in goes back to its top.
      await t.tap(find.text('Agenda').last);
      await t.pumpAndSettle();
      expect(t.getTopLeft(row).dy, greaterThan(at.dy));
    });

    testWidgets('carries the shell between Today and Agenda', (t) async {
      await _open(t, '/today');
      await t.tap(find.text('Agenda'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(shell, findsOneWidget);
      // Words are ready well before the thread has settled.
      await t.pump(const Duration(milliseconds: 110));
      await t.tap(find.text('Water the balcony plants'));
      await t.pumpAndSettle();
      expect(find.text('Already done'), findsOneWidget);
      expect(shell, findsNothing);
    });

    testWidgets('keeps up with quick taps', (t) async {
      await _open(t, '/today');
      for (final place in ['Agenda', 'Today', 'Inbox', 'Agenda', 'Today']) {
        await t.tap(find.text(place).last);
        await t.pump();
        await t.pump(const Duration(milliseconds: 60));
      }
      expect(t.takeException(), isNull);
      await t.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      expect(find.byType(ListView), findsNothing);
      expect(shell, findsNothing);
    });

    testWidgets('is immediate with reduced motion', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await _open(t, '/today');
      await t.tap(find.text('Agenda'));
      await t.pump();
      expect(shell, findsNothing);
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('I’m stuck'), findsNothing);
    });
  });

  testWidgets('Today starts, pauses, finishes and undoes a step', (t) async {
    const step = 'Find the old passport in the blue folder';
    await _open(t, '/today');
    final button = t.getRect(find.text('Resume')).center.dy;
    final chip = t.getRect(find.text('I’m stuck'));

    // The second tap of a double tap must not finish the step.
    await t.tap(find.text('Resume'));
    await t.pump(const Duration(milliseconds: 100));
    await t.tapAt(Offset(150, button));
    await t.pumpAndSettle();
    expect(find.text(step).hitTestable(), findsOneWidget);
    expect(t.getRect(find.text('Step done')).center.dy, button);
    expect(t.getRect(find.text('I’m stuck')), chip);

    await t.tap(find.bySemanticsLabel('Pause'));
    await t.pumpAndSettle();
    expect(find.text('Resume'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Resume'));
    await t.pump(const Duration(seconds: 1));

    await t.tap(find.text('Step done'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Take a photo against the white wall'), findsOneWidget);
    await t.tap(find.text('Undo'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text(step), findsOneWidget);
    expect(find.text('Undo').hitTestable(), findsNothing);

    await t.tap(find.text('Step done'));
    await t.pump();
    await t.pump(const Duration(seconds: 7));
    await t.pumpAndSettle();
    expect(find.text('Undo').hitTestable(), findsNothing);
  });

  testWidgets('a finished task offers one thing to start', (t) async {
    await _open(t, '/today');
    await t.tap(find.text('Resume'));
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Step done'));
    }
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Finished'), findsOneWidget);
    expect(find.text('Send the invoice to Marta'), findsOneWidget);
    final chip = t.getRect(find.text('Choose another'));
    await t.tap(find.text('Choose another'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Water the balcony plants'), findsOneWidget);
    expect(t.getRect(find.text('Choose another')), chip);
    await t.tap(find.text('Start'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Water the balcony plants'), findsOneWidget);
    expect(find.text('Step done'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('finished and running fit small and enlarged-text screens', (
    t,
  ) async {
    for (final language in ['en', 'es']) {
      for (final (size, text) in [
        (const Size(360, 640), 1.0),
        (const Size(360, 740), 1.6),
      ]) {
        await _open(t, '/today', size: size, text: text, language: language);
        final es = language == 'es';
        await t.tap(find.text(es ? 'Retomar' : 'Resume'));
        for (var i = 0; i < 3; i++) {
          await t.pump(const Duration(seconds: 1));
          expect(t.takeException(), isNull, reason: '$size x$text $language');
          await t.tap(find.text(es ? 'Paso listo' : 'Step done'));
        }
        await t.pump(const Duration(seconds: 1));
        expect(find.text(es ? 'Terminaste' : 'Finished'), findsOneWidget);
        expect(t.takeException(), isNull, reason: '$size x$text $language');
        await t.pumpWidget(const SizedBox());
      }
    }
    expect(missingStrings, isEmpty);
  });

  testWidgets('being stuck leads to a smaller step or an easier task', (
    t,
  ) async {
    await _open(t, '/today');
    await t.tap(find.text('I’m stuck'));
    await t.pumpAndSettle();
    await t.tap(find.text('Stand up and walk to the shelf'));
    await t.pumpAndSettle();
    expect(find.text('Stand up and walk to the shelf'), findsOneWidget);
    await t.tap(find.text('I’m stuck'));
    await t.pumpAndSettle();
    await t.tap(find.text('Switch to an easier task'));
    await t.pumpAndSettle();
    await t.tap(find.text('Start with this'));
    await t.pumpAndSettle();
    expect(find.text('Water the balcony plants'), findsOneWidget);
    expect(find.text('Step done'), findsOneWidget);
  });

  testWidgets('a step can be marked and unmarked from the list', (t) async {
    await _open(t, '/today');
    await t.tap(find.text('Renew passport, 2 of 4'));
    await t.pumpAndSettle();
    await t.tap(find.text('Check which documents are needed'));
    await t.pumpAndSettle();
    expect(find.text('Renew passport, 1 of 4'), findsOneWidget);
  });

  group('the snail on Today', () {
    final path = find.byType(SnailPath);
    SnailPathPainter painter(WidgetTester t) =>
        t
                .widget<CustomPaint>(
                  find.descendant(of: path, matching: find.byType(CustomPaint)),
                )
                .painter!
            as SnailPathPainter;
    SnailMood pose(WidgetTester t) => painter(t).mood;
    Rect snail(WidgetTester t) =>
        painter(t).snail(t.getSize(path)).shift(t.getTopLeft(path));
    Future<void> after(WidgetTester t, int ms) async {
      await t.pump();
      await t.pump(Duration(milliseconds: ms));
    }

    testWidgets('looks out when touched asleep, and starts nothing', (t) async {
      for (final size in [const Size(412, 915), const Size(800, 1200)]) {
        await _open(t, '/today', size: size);
        expect(pose(t).out, 0);
        await t.tapAt(snail(t).center);
        await after(t, 1300);
        expect(pose(t).out, closeTo(.36, .01), reason: '$size');
        expect(pose(t).horns, greaterThan(.7));
        // A second tap neither restarts nor hurries it.
        await t.tapAt(snail(t).center);
        await after(t, 500);
        expect(pose(t).look, greaterThan(.2));
        await t.pumpAndSettle();
        expect(pose(t).out, 0);
        expect(find.text('Resume'), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('hides when touched awake, and nods at a smaller step', (
      t,
    ) async {
      await _open(t, '/today');
      await t.tap(find.text('Resume'));
      await t.pumpAndSettle();
      expect(pose(t).out, 1);
      await t.tapAt(snail(t).center);
      await after(t, 1350);
      expect(pose(t).out, 0);
      expect(pose(t).horns, 0);
      await t.pumpAndSettle();
      expect(pose(t).out, 1);
      await t.tap(find.text('I’m stuck'));
      await t.pumpAndSettle();
      await t.tap(find.text('Stand up and walk to the shelf'));
      await t.pumpAndSettle();
      final before = snail(t);
      await t.tap(find.text('Step done'));
      await after(t, 620);
      expect(pose(t).look, closeTo(-.28, .01));
      expect(snail(t), before);
      await t.pumpAndSettle();
      expect(pose(t).look, 0);
      await after(t, 6000);
    });

    testWidgets('leaves a gesture when a button is pressed', (t) async {
      await _open(t, '/today');
      await t.tapAt(snail(t).center);
      await after(t, 1300);
      final before = pose(t);
      await t.tap(find.text('Resume'));
      await t.pump();
      // It carries on from the same pose, without a jump.
      expect(pose(t).out, closeTo(before.out, .01));
      expect(pose(t).horns, closeTo(before.horns, .01));
      expect(pose(t).look, closeTo(before.look, .01));
      expect(find.text('Step done'), findsOneWidget);
      await t.pumpAndSettle();
      expect(pose(t).out, 1);
      expect(pose(t).look, 0);
    });

    testWidgets('moves on with each step, and back when undone', (t) async {
      await _open(t, '/today');
      await t.tap(find.text('Resume'));
      await t.pumpAndSettle();
      final start = snail(t);
      await t.tap(find.text('Step done'));
      await after(t, 1500);
      // It reaches forward: the front leads and the shell follows.
      expect(pose(t).low, greaterThan(.7));
      expect(painter(t).place.front, greaterThan(painter(t).place.shell));
      expect(snail(t).left, greaterThan(start.left));
      await t.pump(const Duration(seconds: 4));
      expect(painter(t).place.front, .5);
      expect(painter(t).place.shell, .5);
      // The ground stays where it was, whatever the next step says.
      expect(snail(t).bottom, start.bottom);
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(snail(t), start);
    });

    testWidgets('reaches the end before it rests, and starts again', (t) async {
      await _open(t, '/today');
      await t.tap(find.text('Resume'));
      await t.pumpAndSettle();
      final ground = snail(t).bottom;
      for (var i = 0; i < 3; i++) {
        await t.tap(find.text('Step done'));
        await after(t, i == 2 ? 2800 : 5000);
      }
      expect(pose(t).out, 1);
      await t.pumpAndSettle();
      expect(pose(t).out, 0);
      expect(painter(t).place.front, 1);
      expect(snail(t).bottom, ground);
      await t.tap(find.text('Start'));
      await t.pumpAndSettle();
      expect(painter(t).place.front, 0);
      expect(pose(t).out, 1);
    });

    testWidgets('stays still with reduced motion', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await _open(t, '/today');
      await t.tapAt(snail(t).center);
      await after(t, 1300);
      expect(pose(t).out, 0);
      await t.tap(find.text('Resume'));
      await t.pump();
      expect(pose(t).out, 1);
      await after(t, 1000);
      await t.tap(find.text('Step done'));
      await t.pump();
      expect(painter(t).place.shell, .5);
      await after(t, 6000);
    });
  });

  testWidgets('a task in Agenda opens before anything happens to it', (
    t,
  ) async {
    await _open(t, '/agenda');
    const plants = 'Water the balcony plants';
    bool struck() =>
        t.widget<Text>(find.text(plants)).style!.decoration ==
        TextDecoration.lineThrough;
    await t.tap(find.text(plants));
    await t.pumpAndSettle();
    expect(find.text('Every 3 days'), findsOneWidget);
    await t.tap(find.text('Already done'));
    await t.pumpAndSettle();
    expect(struck(), isTrue);
    await t.tap(find.text(plants));
    await t.pumpAndSettle();
    await t.tap(find.text('Mark as not done'));
    await t.pumpAndSettle();
    expect(struck(), isFalse);

    // Without a date it is wound up with the rest.
    await t.tap(find.text(plants));
    await t.pumpAndSettle();
    await t.tap(find.text('Leave for someday'));
    await t.pumpAndSettle();
    expect(find.text(plants), findsNothing);
    await t.tap(find.text('Someday'));
    await t.pumpAndSettle();
    expect(find.text(plants), findsOneWidget);
    await t.tap(find.text('Someday'));
    await t.pumpAndSettle();
    expect(find.text(plants), findsNothing);
  });

  testWidgets('starting a task in Agenda leads to Today and puts it first', (
    t,
  ) async {
    await _open(t, '/agenda');
    await t.tap(find.text('Pay rent'));
    await t.pumpAndSettle();
    expect(find.text('Fri 1 Jan, every month, important'), findsOneWidget);
    await t.tap(find.text('Start'));
    await t.pumpAndSettle();
    expect(find.text('Pay rent'), findsOneWidget);
    expect(find.text('Step done'), findsOneWidget);
    await t.tap(find.text('Agenda'));
    await t.pumpAndSettle();
    final rows = [
      for (final title in ['Pay rent', 'Renew passport'])
        t.getTopLeft(find.text(title).hitTestable().first).dy,
    ];
    expect(rows.first, lessThan(rows.last));
  });

  testWidgets('the sheet of a task fits small and enlarged-text screens', (
    t,
  ) async {
    for (final language in ['en', 'es']) {
      for (final (size, text) in [
        (const Size(360, 640), 1.0),
        (const Size(360, 740), 1.6),
      ]) {
        await _open(t, '/agenda', size: size, text: text, language: language);
        final es = language == 'es';
        final someday = find.text(es ? 'Algún día' : 'Someday');
        await t.scrollUntilVisible(someday, 200);
        await t.pumpAndSettle();
        await t.drag(find.byType(ListView), const Offset(0, -2000));
        await t.pumpAndSettle();
        await t.tap(someday);
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.text(es ? 'Pagar la renta' : 'Pay rent').hitTestable(),
          -100,
        );
        await t.pumpAndSettle();
        await t.tap(find.text(es ? 'Pagar la renta' : 'Pay rent'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: '$size x$text $language');
        expect(
          find.text(es ? 'Ya está hecha' : 'Already done'),
          findsOneWidget,
        );
        await t.pumpWidget(const SizedBox());
      }
    }
    expect(missingStrings, isEmpty);
  });

  group('a thought in Inbox', () {
    const thought = 'Reply to Ana about Saturday';
    SampleState state(WidgetTester t) =>
        SampleScope.of(t.element(find.byType(StrandInbox)));
    Future<void> choose(WidgetTester t, String choice) async {
      await t.tap(find.text(thought));
      await t.pumpAndSettle();
      await t.tap(find.text(choice));
      await t.pumpAndSettle();
    }

    testWidgets('opens anywhere on its row, and nothing happens to it yet', (
      t,
    ) async {
      await _open(t, '/inbox');
      await t.tapAt(Offset(400, t.getCenter(find.text(thought)).dy));
      await t.pumpAndSettle();
      expect(find.text('Make it a task'), findsOneWidget);
      expect(find.text('Add to Renew passport'), findsOneWidget);
      await t.tapAt(const Offset(200, 100));
      await t.pumpAndSettle();
      expect(state(t).captures, hasLength(3));
      expect(find.text('Undo'), findsNothing);
    });

    testWidgets('can be sorted and taken back, and the list stays still', (
      t,
    ) async {
      await _open(t, '/inbox');
      final s = state(t);
      final before = [...s.captures];
      final next = t.getRect(find.text('Buy printer paper'));
      for (final (choice, there) in [
        ('Make it a task', () => s.agenda.any((a) => a.title == thought)),
        ('Add to Renew passport', () => s.steps.any((a) => a.text == thought)),
        ('Let it go', () => true),
      ]) {
        await choose(t, choice);
        expect(s.captures, hasLength(2), reason: choice);
        expect(there(), isTrue, reason: choice);
        expect(t.getRect(find.text('Buy printer paper')), next);
        await t.tap(find.text('Undo'));
        await t.pumpAndSettle();
        expect(s.captures, before, reason: choice);
        if (choice != 'Let it go') expect(there(), isFalse, reason: choice);
      }
    });

    testWidgets('leaves its row on the next visit', (t) async {
      await _open(t, '/inbox');
      await choose(t, 'Let it go');
      expect(find.text(thought), findsWidgets);
      await t.tap(find.text('Today'));
      await t.pumpAndSettle();
      await t.tap(find.text('Inbox'));
      await t.pumpAndSettle();
      expect(find.text(thought), findsNothing);
      expect(find.text('Buy printer paper'), findsOneWidget);
      expect(find.text('Undo'), findsNothing);
    });

    testWidgets('fits small and enlarged-text screens, sorted or not', (
      t,
    ) async {
      for (final language in ['en', 'es']) {
        for (final (size, text) in [
          (const Size(320, 568), 1.0),
          (const Size(360, 740), 2.0),
        ]) {
          await _open(t, '/inbox', size: size, text: text, language: language);
          final s = state(t);
          s.capture('Ask Luis if he still has the ladder I lent him in June');
          await t.pumpAndSettle();
          await t.tap(find.textContaining('Luis'));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '$size $language');
          await t.ensureVisible(find.byType(StrandButton).last);
          await t.tap(find.byType(StrandButton).last);
          await t.pumpAndSettle();
          expect(s.captures, hasLength(3));
          expect(t.takeException(), isNull, reason: '$size $language');
          s.update(s.captures.clear);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '$size $language');
          await t.pumpWidget(const SizedBox());
        }
      }
      missingStrings.removeWhere((m) => m.contains('Luis'));
      expect(missingStrings, isEmpty, reason: 'not in Spanish yet');
    });
  });

  testWidgets('plain text has our ink, not one of Material’s', (t) async {
    for (final (brightness, c) in [
      (Brightness.light, StrandColors.light),
      (Brightness.dark, StrandColors.dark),
    ]) {
      await _open(t, '/today', brightness: brightness);
      final step = t.renderObject<RenderParagraph>(
        find.text('Find the old passport in the blue folder'),
      );
      expect(step.text.style!.color, c.ink);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the last row of a list can be scrolled clear of the piece', (
    t,
  ) async {
    await _open(t, '/agenda', size: const Size(360, 640));
    for (var i = 0; i < 2; i++) {
      await t.drag(find.byType(ListView), const Offset(0, -2000));
      await t.pumpAndSettle();
      if (i == 0) await t.tap(find.text('Someday'));
      await t.pumpAndSettle();
    }
    expect(find.text('Fix the squeaky door').hitTestable(), findsOneWidget);
  });

  testWidgets('the list of all screens needs its debug flag', (t) async {
    await _open(t, '/settings', size: const Size(412, 2000));
    expect(find.text('Import a copy'), findsOneWidget);
    expect(
      find.text('All screens'),
      allScreens ? findsOneWidget : findsNothing,
    );
  });

  testWidgets('reduced motion skips the opening', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(const PrototypeApp());
    await t.pump(const Duration(milliseconds: 300));
    await t.pump();
    await t.tap(find.text('Skip'));
    await t.pump();
    await t.pump();
    expect(find.text('What is your first step?').hitTestable(), findsOneWidget);
  });

  testWidgets('leaving the app does not turn the page', (t) async {
    await _open(t, '/onboarding');
    t.view.systemGestureInsets = const FakeViewPadding(left: 30, right: 30);
    await t.pump();
    expect(find.text('Swipe to see more'), findsOneWidget);
    final next = find.text('Set distractions aside').hitTestable();
    for (final (from, by) in [
      (const Offset(300, 908), const Offset(-250, -200)),
      (const Offset(406, 400), const Offset(-250, 0)),
    ]) {
      await t.dragFrom(from, by);
      await t.pumpAndSettle();
      expect(next, findsNothing, reason: 'from $from');
    }
    await t.dragFrom(const Offset(350, 400), const Offset(-250, 0));
    await t.pumpAndSettle();
    expect(next, findsOneWidget);
  });

  testWidgets('the first page leans once to show it can be swiped', (t) async {
    await t.pumpWidget(const PrototypeApp());
    await t.pump(const Duration(milliseconds: 300));
    final pages = find.byType(PageView);
    double offset() => t.widget<PageView>(pages).controller!.offset;
    var furthest = 0.0;
    for (var i = 0; i < 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
      if (offset() > furthest) furthest = offset();
    }
    expect(furthest, greaterThan(40));
    expect(offset(), 0);
    expect(find.text('One step at a time').hitTestable(), findsOneWidget);
  });

  testWidgets('a tap cuts the opening short', (t) async {
    await t.pumpWidget(const PrototypeApp());
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Skip'), findsNothing);
    await t.tapAt(const Offset(200, 300));
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    expect(find.text('Skip').hitTestable(), findsOneWidget);
  });

  testWidgets('later launches show the name and open Today', (t) async {
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    for (final still in [false, true]) {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: still);
      await t.pumpWidget(PrototypeApp(key: UniqueKey(), welcomed: true));
      var name = 0.0;
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 100));
        for (final w in t.widgetList<CustomPaint>(find.byType(CustomPaint))) {
          if (w.painter case final SnailPainter p) name = max(name, p.name);
        }
      }
      // By then every letter has landed.
      expect(name, greaterThan(2.6), reason: 'still: $still');
      expect(find.text('Resume'), findsOneWidget);
      expect(find.byType(StrandLoading), findsNothing);
    }
  });

  testWidgets('the welcome counts as seen on reaching Today', (t) async {
    final calls = <String>[];
    void answer(Future<Object?>? Function(MethodCall)? handler) => t
        .binding
        .defaultBinaryMessenger
        .setMockMethodCallHandler(welcomedChannel, handler);
    addTearDown(() => answer(null));
    answer((call) async {
      calls.add(call.method);
      return null;
    });
    await _open(t, '/');
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    // Closing the app here would show it again.
    expect(calls, isEmpty);
    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    expect(calls, ['write']);

    answer((call) async => true);
    expect(await wasWelcomed(), isTrue);
    // A phone that cannot tell shows the welcome and still opens the app.
    answer((call) async => throw PlatformException(code: 'read'));
    expect(await wasWelcomed(), isFalse);
    await setWelcomed();
  });

  test('text colours reach WCAG AA', () {
    final pairs = <String, (Color, Color)>{
      for (final (n, c) in [
        ('light', StrandColors.light),
        ('dark', StrandColors.dark),
      ]) ...{
        '$n ink': (c.ink, c.ground),
        '$n quiet': (c.quiet, c.ground),
        '$n quiet on sheet': (c.quiet, c.raised),
        '$n thread': (c.thread, c.ground),
        '$n thread on wash': (c.thread, c.wash),
        '$n branch': (c.branch, c.ground),
        '$n button': (c.onThread, c.thread),
        '$n capture': (c.branch, c.branchWash),
        '$n badge': (c.raised, c.branch),
        '$n place': (c.quiet, c.raised),
      },
    };
    final low = {
      for (final e in pairs.entries)
        if (_contrast(e.value.$1, e.value.$2) < 4.5)
          e.key: _contrast(e.value.$1, e.value.$2).toStringAsFixed(2),
    };
    expect(low, isEmpty);
    // A line, not text.
    for (final c in [StrandColors.light, StrandColors.dark]) {
      expect(_contrast(c.loose, c.ground), greaterThan(3));
      expect(_contrast(c.loose, c.raised), greaterThan(3));
    }
  });
}
