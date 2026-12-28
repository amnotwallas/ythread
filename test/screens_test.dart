import 'dart:convert';
import 'dart:math' show max;

import 'package:flutter/cupertino.dart' show CupertinoDatePicker;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ythread/app.dart';
import 'package:ythread/directions/strand/strand_agenda.dart';
import 'package:ythread/directions/strand/strand_live_snail.dart';
import 'package:ythread/directions/strand/strand_opening.dart';
import 'package:ythread/directions/strand/strand_settings.dart';
import 'package:ythread/directions/strand/strand_shell.dart';
import 'package:ythread/directions/strand/strand_snail_path.dart';
import 'package:ythread/directions/strand/strand_style.dart';
import 'package:ythread/directions/strand/strand_today.dart';
import 'package:ythread/directions/strand/strand_walk.dart';
import 'package:ythread/directions/strand/strand_when.dart';
import 'package:ythread/prototype/dates.dart';
import 'package:ythread/prototype/reminders.dart';
import 'package:ythread/prototype/review_home.dart';
import 'package:ythread/prototype/sample_state.dart';
import 'package:ythread/prototype/saved.dart';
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
  bool sample = true,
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
  await t.pumpWidget(
    PrototypeApp(initialRoute: route, welcomed: welcomed, sample: sample),
  );
  await t.pump(const Duration(milliseconds: 800));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
}

SampleState _state(WidgetTester t) =>
    SampleScope.of(t.element(find.byType(Scaffold).last));

AgendaItem _item(WidgetTester t, String title) =>
    _state(t).agenda.singleWhere((item) => item.title == title);

/// Stands in for the phone. [allowed] is what it answers about notifying, and
/// [opened] the task of a tapped reminder, and [later] the ones put off.
List<MethodCall> _phone({
  bool Function()? allowed,
  String? Function()? opened,
  Map<String, String> Function()? later,
}) {
  final calls = <MethodCall>[];
  final messenger = TestWidgetsFlutterBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(remindersChannel, (call) async {
    calls.add(call);
    return switch (call.method) {
      'allowed' || 'ask' => allowed?.call() ?? true,
      'takeOpened' => opened?.call(),
      'takeLater' => later?.call(),
      _ => null,
    };
  });
  addTearDown(() => messenger.setMockMethodCallHandler(remindersChannel, null));
  return calls;
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  setUpAll(_loadFonts);
  setUp(_phone);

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

  testWidgets('writing something down keeps the active step', (t) async {
    const step = 'Find the old passport in the blue folder';
    final add = find.bySemanticsLabel('Write something down');
    await _open(t, '/today');
    for (final (text, choice, section) in [
      ('Call the bank', null, Section.ideas),
      ('Buy bread', 'Today', Section.today),
    ]) {
      await t.tap(add);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), text);
      if (choice != null) {
        await t.tap(find.widgetWithText(StrandChoice, choice));
      }
      await t.tap(find.text('Keep it'));
      await t.pumpAndSettle();
      expect(_item(t, text).section, section);
      expect(find.text(step), findsOneWidget);
    }
    // Nothing written, nothing kept.
    final before = _state(t).agenda.length;
    await t.tap(add);
    await t.pumpAndSettle();
    await t.tap(find.text('Keep it'));
    await t.pumpAndSettle();
    expect(_state(t).agenda, hasLength(before));

    // Another day comes from the month, and shows that it is being asked for.
    bool on(String choice) =>
        t.widget<StrandChoice>(find.widgetWithText(StrandChoice, choice)).on;
    await t.tap(add);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'See the exhibition');
    expect(on('Ideas'), isTrue);
    await t.tap(find.text('Another day'));
    await t.pumpAndSettle();
    expect((on('Ideas'), on('Another day')), (false, true));
    // Going back to the words leaves things as they were.
    await t.tap(find.byType(TextField));
    await t.pumpAndSettle();
    expect((on('Ideas'), on('Another day')), (true, false));
    await t.tap(find.text('Another day'));
    await t.pumpAndSettle();
    await t.tap(find.text('30'));
    await t.pumpAndSettle();
    expect(on('Wed, Dec 30'), isTrue);
    await t.tap(find.text('Keep it'));
    await t.pumpAndSettle();
    expect(_item(t, 'See the exhibition').day, DateTime(2026, 12, 30));
  });

  testWidgets('an hour and a reminder can be set while writing', (t) async {
    await _open(t, '/today');
    Future<void> tap(Finder what) async {
      await t.tap(what);
      await t.pumpAndSettle();
    }

    bool on(String choice) =>
        t.widget<StrandChoice>(find.widgetWithText(StrandChoice, choice)).on;

    await tap(find.bySemanticsLabel('Write something down'));
    await t.enterText(find.byType(TextField), 'Call the dentist');
    expect(find.text('Time'), findsNothing);
    // A reminder needs a day and an hour that is still to come.
    await tap(find.text('Remind me'));
    expect(on('Today'), isTrue);
    expect(find.text('5:00 PM').hitTestable(), findsOneWidget);
    await tap(find.widgetWithText(StrandChoice, 'Ideas'));
    expect(find.text('No time'), findsOneWidget);
    await tap(find.text('Another day'));
    await tap(find.text('27'));
    expect(on('Tomorrow'), isTrue);
    await tap(find.text('Remind me'));
    expect(find.text('9:00 AM'), findsOneWidget);

    // The hours and the keyboard take turns.
    await tap(find.byType(TextField));
    expect(t.testTextInput.isVisible, isTrue);
    await tap(find.text('Time'));
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    expect(t.testTextInput.isVisible, isFalse);
    await tap(find.byType(TextField));
    expect(find.byType(CupertinoDatePicker), findsNothing);
    expect(t.testTextInput.isVisible, isTrue);

    await tap(find.text('Keep it'));
    final item = _item(t, 'Call the dentist');
    expect(item.day, tomorrow);
    expect(item.time, const TimeOfDay(hour: 9, minute: 0));
    expect(_state(t).coming, contains(item));
  });

  testWidgets('a note and steps can be written with it', (t) async {
    await _open(t, '/today');
    Finder field(String text) => find.widgetWithText(TextField, text);
    Future<void> tap(Finder what) async {
      await t.tap(what);
      await t.pumpAndSettle();
    }

    Future<void> enter(TextInputAction action) async {
      await t.testTextInput.receiveAction(action);
      await t.pumpAndSettle();
    }

    await tap(find.bySemanticsLabel('Write something down'));
    await t.enterText(find.byType(TextField), 'See the doctor');
    // Each one goes to its place, ready to be written.
    await tap(find.text('Steps'));
    expect(find.text('Steps'), findsNothing);
    for (final step in ['Find the results', 'Write my questons', 'Oops']) {
      t.testTextInput.enterText(step);
      await enter(TextInputAction.next);
    }
    await tap(find.text('Note'));
    t.testTextInput.enterText('Bring the prescription');
    await t.pumpAndSettle();
    expect(find.text('Note'), findsNothing);

    // They can be corrected, or left empty to go.
    await t.enterText(field('Write my questons'), 'Write my questions');
    await enter(TextInputAction.done);
    await t.enterText(field('Oops'), '');
    await enter(TextInputAction.done);
    expect(find.byType(TextField), findsNWidgets(5));

    // The month leaves the words alone, and one still being written counts.
    await tap(find.text('Another day'));
    await tap(find.byTooltip('Next month'));
    await tap(find.text('12'));
    await t.enterText(field('Add a step'), 'Leave early');
    await tap(find.text('Keep it'));
    final item = _item(t, 'See the doctor');
    expect(item.note, 'Bring the prescription');
    expect(item.day, DateTime(2027, 1, 12));
    expect(
      [for (final step in item.steps) step.text],
      ['Find the results', 'Write my questions', 'Leave early'],
    );
  });

  testWidgets('writing fits above the keyboard on a small screen', (t) async {
    await _open(t, '/today', size: const Size(360, 640));
    final keyboard = FakeViewPadding(bottom: 280 * t.view.devicePixelRatio);
    t.view.viewInsets = keyboard;
    addTearDown(t.view.resetViewInsets);
    await t.tap(find.bySemanticsLabel('Write something down'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    for (final what in [
      find.byType(TextField),
      find.text('Steps'),
      find.text('Keep it'),
    ]) {
      expect(what.hitTestable(), findsOneWidget);
      expect(t.getRect(what).bottom, lessThanOrEqualTo(360));
    }
    // The line for the next step stays in sight.
    await t.tap(find.text('Steps'));
    await t.pumpAndSettle();
    for (final step in ['One', 'Two', 'Three', 'Four']) {
      t.testTextInput.enterText(step);
      await t.testTextInput.receiveAction(TextInputAction.next);
      await t.pumpAndSettle();
      expect(
        find.widgetWithText(TextField, 'Add a step').hitTestable(),
        findsOneWidget,
        reason: step,
      );
    }
    // And so does the month, once the keyboard makes way for it.
    await t.ensureVisible(find.text('Another day'));
    await t.pumpAndSettle();
    await t.tap(find.text('Another day'));
    t.view.viewInsets = FakeViewPadding.zero;
    await t.pumpAndSettle();
    expect(find.text('30').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('tap targets are large enough and labelled', (t) async {
    final handle = t.ensureSemantics();
    for (final route in [
      'today',
      'agenda',
      'task',
      'reminders',
      'settings',
      'privacy',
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
    final capture = find.bySemanticsLabel('Write something down');
    final places = <Rect>{};
    for (final route in ['today', 'agenda', 'reminders']) {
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
    await t.tap(find.text('Reminders'));
    await t.pumpAndSettle();
    expect(find.text('Coming up'), findsOneWidget);
    await t.tap(find.text('Agenda'));
    await t.pumpAndSettle();
    expect(find.text('Reply to Ana about Saturday'), findsOneWidget);
    // What is for today is only in Today.
    expect(find.text('Send the invoice to Marta'), findsNothing);
    await t.tap(find.text('Paused'));
    await t.pumpAndSettle();
    expect(find.text('Step done'), findsOneWidget);
  });

  group('going from one place to another', () {
    testWidgets('finds each place as it was left', (t) async {
      await _open(t, '/agenda');
      await t.tap(find.text('Someday'));
      await t.pumpAndSettle();
      await t.drag(find.byType(StrandAgenda), const Offset(0, -150));
      await t.pumpAndSettle();
      final row = find.text('Learn to sharpen kitchen knives');
      final at = t.getTopLeft(row);

      await t.tap(find.text('Reminders'));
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

    testWidgets('can be used before the thread has settled', (t) async {
      await _open(t, '/today');
      await t.tap(find.text('Agenda'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 210));
      await t.tap(find.text('Pay rent'));
      await t.pumpAndSettle();
      expect(find.text('Already done'), findsOneWidget);
    });

    testWidgets('keeps up with quick taps', (t) async {
      await _open(t, '/today');
      for (final place in ['Agenda', 'Today', 'Reminders', 'Agenda', 'Today']) {
        await t.tap(find.text(place).last);
        await t.pump();
        await t.pump(const Duration(milliseconds: 60));
      }
      expect(t.takeException(), isNull);
      await t.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      expect(find.byType(StrandAgenda), findsNothing);
    });

    testWidgets('is immediate with reduced motion', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await _open(t, '/today');
      await t.tap(find.text('Agenda'));
      await t.pump();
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
    expect(find.text('Next, at 5:00 PM'), findsOneWidget);
    expect(find.text('Send the invoice to Marta'), findsOneWidget);
    await t.tap(find.text('Start'));
    await t.pump(const Duration(seconds: 1));
    expect(
      find.text('Send the invoice to Marta').hitTestable(),
      findsOneWidget,
    );
    expect(find.text('Step done'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 1));
  });

  SampleState sample(WidgetTester t) =>
      SampleScope.of(t.element(find.byType(Scaffold).first));

  testWidgets('choosing another pulls an easy one out of the tangle', (
    t,
  ) async {
    await _open(t, '/today');
    final s = sample(t);
    s.remove(s.current);
    await t.pumpAndSettle();
    await t.tap(find.text('Choose another'));
    await t.pumpAndSettle();
    expect(find.text('Water the balcony plants'), findsOneWidget);
    await t.tap(find.text('Show me a different one'));
    await t.pumpAndSettle();
    expect(find.text('Water the balcony plants'), findsNothing);
    expect(find.text('Confirm the dentist'), findsOneWidget);
    // Looking does not start anything.
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(s.busy, isFalse);
    expect(find.text('Send the invoice to Marta'), findsOneWidget);

    await t.tap(find.text('Choose another'));
    await t.pumpAndSettle();
    await t.tap(find.text('Start with this'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Water the balcony plants').hitTestable(), findsOneWidget);
    expect(find.text('Step done'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('without an easy one the tangle offers the others', (t) async {
    await _open(t, '/today');
    final s = sample(t);
    s.remove(s.current);
    for (final (title, _) in s.easyPicks) {
      s.remove(s.agenda.firstWhere((item) => item.title == title));
    }
    await t.pumpAndSettle();
    await t.tap(find.text('Choose another'));
    await t.pumpAndSettle();
    // Not the one that was already suggested.
    expect(find.text('Take out the trash'), findsOneWidget);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();

    for (final item in s.waiting.skip(1).toList()) {
      s.remove(item);
    }
    await t.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Choose another'), findsNothing);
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

  testWidgets('the rest of today is further down', (t) async {
    for (final size in [const Size(412, 915), const Size(360, 640)]) {
      await _open(t, '/today', size: size);
      final last = find.text('Take out the trash');
      expect(last.hitTestable(), findsNothing, reason: '$size');
      await t.drag(find.text('I’m stuck'), const Offset(0, -900));
      await t.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget, reason: '$size');
      // Starting one brings it to the top.
      await t.tap(last);
      await t.pumpAndSettle();
      await t.tap(find.text('Start'));
      await t.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      expect(find.text('Step done'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets(
    'what is finished today is further up',
    (t) async {
      for (final (size, text) in [
        (const Size(412, 915), 1.0),
        (const Size(360, 640), 1.6),
      ]) {
        await _open(t, '/today', size: size, text: text);
        const step = 'Find the old passport in the blue folder';
        final trash = _item(t, 'Take out the trash');
        final plants = _item(t, 'Water the balcony plants');
        final place = t.getRect(find.text(step));
        final scroll = t.state<ScrollableState>(
          find.byType(Scrollable).hitTestable().first,
        );
        expect(scroll.position.minScrollExtent, 0);

        // Finishing something else leaves the step where it is.
        _state(t)
          ..setDone(plants, true)
          ..setDone(trash, true);
        await t.pumpAndSettle();
        expect(t.getRect(find.text(step)), place, reason: '$size');
        expect(find.text(trash.title).hitTestable(), findsNothing);

        await t.dragFrom(place.center, const Offset(0, 260));
        await t.pumpAndSettle();
        // The last one is the closest.
        final last = find.text(trash.title).hitTestable();
        expect(last, findsOneWidget);
        expect(
          t.getRect(find.text(plants.title)).bottom,
          lessThan(t.getRect(last).top),
        );
        expect(t.takeException(), isNull);

        // It opens like any other, and can go back to what is left.
        await t.tap(last);
        await t.pumpAndSettle();
        await t.tap(find.text('Mark as not done'));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Close'));
        await t.pumpAndSettle();
        expect(_state(t).behind, [plants]);
        expect(_state(t).waiting, contains(trash));

        // Touching Today leads back to the step.
        await t.tap(find.text('Today').hitTestable().last);
        await t.pumpAndSettle();
        expect(t.getRect(find.text(step)), place);

        // So does starting something from up there.
        await t.dragFrom(place.center, const Offset(0, 260));
        await t.pumpAndSettle();
        expect(scroll.position.pixels, lessThan(0));
        _state(t).begin(trash);
        await t.pumpAndSettle();
        expect(scroll.position.pixels, 0);
        expect(find.text(trash.title).hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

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

    final walk = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is StrandWalk,
    );
    Offset front(WidgetTester t) {
      final painter = t.widget<CustomPaint>(walk).painter! as StrandWalk;
      return t.getTopLeft(walk) + painter.front;
    }

    Future<void> start(WidgetTester t, String title) async {
      _state(t).begin(_item(t, title));
      await t.pump();
      // The page goes back to its top in the next frame.
      await t.pump();
    }

    testWidgets('walks to the next task along the thread', (t) async {
      for (final (size, text) in [
        (const Size(412, 915), 1.0),
        (const Size(360, 640), 1.0),
        (const Size(360, 640), 2.0),
        (const Size(800, 1200), 1.0),
      ]) {
        await _open(t, '/today', size: size, text: text);
        await t.drag(find.byType(CustomScrollView).first, const Offset(0, -60));
        await t.pumpAndSettle();
        final before = snail(t);
        await start(t, 'Send the invoice to Marta');
        // It leaves from where it was, on the same ground.
        expect(front(t).dy, closeTo(before.bottom - 6, .5), reason: '$size');
        expect(front(t).dx, closeTo(before.right - 60, .5), reason: '$size');
        // The new step can be used at once, though the snail is still away.
        expect(find.text('Step done').hitTestable(), findsOneWidget);
        await t.pump(const Duration(milliseconds: 300));
        expect(find.bySemanticsLabel('Step done'), findsOneWidget);
        var last = front(t);
        for (var i = 0; i < 65; i++) {
          await t.pump(const Duration(milliseconds: 100));
          final now = front(t);
          expect(now.dx, inInclusiveRange(30, size.width - 20));
          expect((now - last).distance, lessThan(90), reason: '$i');
          last = now;
        }
        await t.pumpAndSettle();
        expect(walk, findsNothing);
        expect(snail(t).right - 60, closeTo(last.dx, .5));
        expect(snail(t).bottom - 6, closeTo(last.dy, .5));
        expect(find.text('Send the invoice to Marta'), findsOneWidget);
        expect(
          t
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .pixels,
          0,
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('sets off and arrives without a jump', (t) async {
      /// What is drawn around the snail.
      Future<List<int>> drawn(Rect at) async {
        final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
        final bytes = await t.runAsync(() async {
          final image = await layer.toImage(at);
          return image.toByteData();
        });
        return bytes!.buffer.asUint8List();
      }

      void same(List<int> a, List<int> b) {
        var off = 0;
        for (var i = 0; i < a.length; i++) {
          if ((a[i] - b[i]).abs() > 90) off++;
        }
        expect(off / a.length, lessThan(.002));
      }

      await _open(t, '/today');
      await t.tap(find.text('Resume'));
      await t.pumpAndSettle();
      final around = snail(t).inflate(20);
      final before = await drawn(around);
      await start(t, 'Send the invoice to Marta');
      same(before, await drawn(around));
      await t.pump(const Duration(milliseconds: 6980));
      expect(walk, findsOneWidget);
      final last = await drawn(around);
      await t.pumpAndSettle();
      expect(walk, findsNothing);
      same(last, await drawn(around));
    });

    testWidgets('its thread runs into the next row without a break', (t) async {
      /// Where the thread crosses a line one pixel high.
      Future<double> across(double y) async {
        final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
        final bytes = await t.runAsync(() async {
          final image = await layer.toImage(Rect.fromLTWH(0, y, 62, 1));
          return image.toByteData();
        });
        final light = bytes!.buffer.asUint8List();
        var sum = 0.0, weight = 0.0;
        for (var x = 0; x < 62; x++) {
          final dark = 243.0 - light[x * 4];
          if (dark < 30) continue;
          sum += x * dark;
          weight += dark;
        }
        return sum / weight;
      }

      await _open(t, '/today');
      for (final title in [
        'Send the invoice to Marta',
        'Water the balcony plants',
        'Renew passport',
      ]) {
        // What comes after is another one each time, with a clock or a loop.
        _state(t)
          ..setDone(_item(t, 'Send the invoice to Marta'), title[0] == 'W')
          ..begin(_item(t, title));
        await t.pumpAndSettle();
        final seam = t.getBottomLeft(path).dy.roundToDouble();
        expect(
          await across(seam - 1),
          closeTo(await across(seam), 1),
          reason: title,
        );
      }
    });

    testWidgets('can be left behind while it walks', (t) async {
      await _open(t, '/today');
      final slides = _item(t, 'Slides for the project review');
      await start(t, slides.title);
      await t.pump(const Duration(seconds: 1));
      // A step finished under way counts now; the snail catches up later.
      await t.tap(find.text('Step done'));
      await t.pump(const Duration(milliseconds: 400));
      expect(slides.stepsDone, 1);
      expect(find.text('Write a rough draft').hitTestable(), findsOneWidget);
      expect(walk, findsOneWidget);
      await t.pumpAndSettle();
      expect(painter(t).place.front, closeTo(1 / 3, .001));

      // Another task under way is another path at once.
      await start(t, 'Take out the trash');
      await t.pump(const Duration(seconds: 1));
      await start(t, 'Water the balcony plants');
      expect(walk, findsNothing);
      await t.pumpAndSettle();
      expect(path, findsOneWidget);
      expect(painter(t).place.front, 0);

      // Nobody watches it from another place.
      await start(t, 'Take out the trash');
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Agenda'));
      await t.pumpAndSettle();
      await t.tap(find.text('Today').first);
      await t.pumpAndSettle();
      expect(walk, findsNothing);
      expect(pose(t).out, 1);
      expect(t.takeException(), isNull);
      await after(t, 6000);
    });

    testWidgets('does not walk with reduced motion', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await _open(t, '/today');
      await start(t, 'Take out the trash');
      expect(walk, findsNothing);
      expect(find.text('Take out the trash').hitTestable(), findsOneWidget);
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

  group('a task', () {
    const slides = 'Slides for the project review';
    Finder field(String text) => find.widgetWithText(TextField, text);
    bool struck(WidgetTester t, String title) =>
        t.widget<Text>(find.text(title)).style!.decoration ==
        TextDecoration.lineThrough;

    testWidgets('opens before anything happens to it', (t) async {
      await _open(t, '/agenda');
      await t.tapAt(Offset(400, t.getCenter(find.text('Pay rent')).dy));
      await t.pumpAndSettle();
      expect(find.text('Fri, Jan 1, 9:00 AM'), findsOneWidget);
      await t.tap(find.text('Already done'));
      await t.pumpAndSettle();
      expect(struck(t, 'Pay rent'), isTrue);
      await t.tap(find.text('Pay rent'));
      await t.pumpAndSettle();
      await t.tap(find.text('Mark as not done'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      expect(struck(t, 'Pay rent'), isFalse);
    });

    testWidgets('takes steps, one after another', (t) async {
      await _open(t, '/agenda');
      await t.tap(find.text('Pay rent'));
      await t.pumpAndSettle();
      final add = field('Add a step');
      await t.tap(add);
      for (final step in ['Find the account number', 'Send the transfer']) {
        await t.enterText(add, step);
        await t.testTextInput.receiveAction(TextInputAction.next);
        await t.pumpAndSettle();
      }
      // The line stays open: the next one needs no other tap.
      t.testTextInput.enterText('Keep the receipt');
      await t.pumpAndSettle();
      expect(field('Keep the receipt'), findsOneWidget);
      // Closing keeps what was still being written.
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      final rent = _item(t, 'Pay rent');
      expect(rent.note, isEmpty);
      expect(rent.steps.removeLast().text, 'Keep the receipt');
      await t.tap(find.text('Pay rent'));
      await t.pumpAndSettle();
      expect(
        [for (final step in rent.steps) step.text],
        ['Find the account number', 'Send the transfer'],
      );

      // Words change where they are, and a step left empty goes.
      await t.enterText(field('Find the account number'), 'Ask for the number');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(rent.steps.first.text, 'Ask for the number');
      await t.enterText(field('Send the transfer'), '');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(rent.steps, hasLength(1));

      // The loop marks it. The last one finishes the task.
      await t.tapAt(Offset(30, t.getCenter(field('Ask for the number')).dy));
      await t.pumpAndSettle();
      expect(rent.steps.single.done, isTrue);
      expect(find.text('Mark as not done'), findsOneWidget);
    });

    testWidgets('can be renamed, but not left without a name', (t) async {
      await _open(t, '/agenda');
      await t.tap(find.text('Pay rent'));
      await t.pumpAndSettle();
      final rent = _item(t, 'Pay rent');
      await t.enterText(field('Pay rent'), 'Pay the rent');
      await t.enterText(field('Pay the rent'), '');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(rent.title, 'Pay the rent');
      expect(field('Pay the rent'), findsOneWidget);
      await t.enterText(field('Add a note'), 'Ask for the receipt');
      expect(rent.note, 'Ask for the receipt');
    });

    testWidgets('gets a day, an hour and a reminder', (t) async {
      await _open(t, '/agenda');
      await t.tap(find.text('Buy printer paper'));
      await t.pumpAndSettle();
      final item = _item(t, 'Buy printer paper');
      await t.tap(find.text('Add a date'));
      await t.pumpAndSettle();
      // Days that are gone cannot be chosen.
      await t.tap(find.text('10'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Next month'));
      await t.pumpAndSettle();
      final done = t.getRect(find.text('Done'));
      await t.tap(find.text('12'));
      await t.pumpAndSettle();
      await t.tap(find.text('Remind me'));
      await t.pumpAndSettle();
      expect(find.text('9:00 AM'), findsOneWidget);
      // The hour takes the place of the month; nothing else moves.
      await t.tap(find.text('Time'));
      await t.pumpAndSettle();
      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      expect(find.byType(StrandMonth), findsNothing);
      expect(t.getRect(find.text('Done')), done);
      expect(item.day, isNull);
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(find.text('Tue, Jan 12, 9:00 AM'), findsOneWidget);
      expect(_state(t).coming, contains(item));

      // Someday has no hour and nothing to remind of.
      await t.tap(find.text('Tue, Jan 12, 9:00 AM'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(StrandChoice, 'Someday'));
      await t.pumpAndSettle();
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(item.section, Section.someday);
      expect(item.time, isNull);
      expect(item.remind, isFalse);
    });

    testWidgets('can be deleted and taken back until the next visit', (
      t,
    ) async {
      // So narrow that the row has no room for anything more.
      await _open(t, '/agenda', size: const Size(330, 915));
      const idea = 'Reply to Ana about Saturday';
      final next = t.getRect(find.text('Buy printer paper'));
      Future<void> delete() async {
        await t.tap(find.text(idea));
        await t.pumpAndSettle();
        await t.tap(find.text('Delete'));
        await t.pumpAndSettle();
        expect(t.getRect(find.text('Buy printer paper')), next);
      }

      await delete();
      await t.tap(find.text('Undo').hitTestable());
      await t.pumpAndSettle();
      expect(_item(t, idea).removed, isFalse);
      expect(find.text('Undo'), findsNothing);
      await delete();
      await t.tap(find.text('Reminders'));
      await t.pumpAndSettle();
      await t.tap(find.text('Agenda'));
      await t.pumpAndSettle();
      expect(find.text(idea), findsNothing);
    });

    testWidgets('started from Agenda leads to Today', (t) async {
      await _open(t, '/agenda');
      await t.tap(find.text(slides));
      await t.pumpAndSettle();
      await t.tap(find.text('Start'));
      await t.pumpAndSettle();
      expect(find.text('$slides, 1 of 3'), findsOneWidget);
      expect(find.text('Gather this month’s numbers'), findsOneWidget);
      expect(find.text('Step done'), findsOneWidget);
      await t.tap(find.text('Agenda'));
      await t.pumpAndSettle();
      expect(find.text(slides), findsNothing);
    });

    testWidgets('in progress opens from Today, and may leave it empty', (
      t,
    ) async {
      await _open(t, '/today');
      await t.tap(find.text('Renew passport, 2 of 4'));
      await t.pumpAndSettle();
      final first = field('Check which documents are needed');
      await t.tapAt(Offset(30, t.getCenter(first).dy));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      expect(find.text('Renew passport, 1 of 4'), findsOneWidget);

      await t.tap(find.text('Renew passport, 1 of 4'));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(find.text('Nothing in progress'), findsOneWidget);
      expect(find.text('Next, at 5:00 PM'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
      await t.tap(find.text('Agenda'));
      await t.pumpAndSettle();
      expect(find.text('Nothing in progress'), findsOneWidget);
    });

    testWidgets('and its dates fit small and enlarged-text screens', (t) async {
      for (final language in ['en', 'es']) {
        final es = language == 'es';
        for (final (size, text) in [
          (const Size(320, 568), 1.0),
          (const Size(360, 740), 2.0),
        ]) {
          await _open(t, '/task', size: size, text: text, language: language);
          await t.tap(find.textContaining(es ? 'Mar, 5 ene' : 'Tue, Jan 5'));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '$size $language');
          final hour = find.text(es ? 'Hora' : 'Time');
          await t.ensureVisible(hour);
          await t.pumpAndSettle();
          await t.tap(hour);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '$size $language');
          await t.tap(find.text(es ? 'Listo' : 'Done'));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '$size $language');
          await t.pumpWidget(const SizedBox());

          await _open(
            t,
            '/capture',
            size: size,
            text: text,
            language: language,
          );
          final other = find.text(es ? 'Otro día' : 'Another day');
          await t.ensureVisible(other);
          await t.pumpAndSettle();
          await t.tap(other);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '$size $language');
          await t.pumpWidget(const SizedBox());
        }
      }
      expect(missingStrings, isEmpty, reason: 'not in Spanish yet');
    });
  });

  group('reminders', () {
    Finder fresh() => find.bySemanticsLabel('Reminders, something new');

    testWidgets('stop being new once seen, and open their task', (t) async {
      final handle = t.ensureSemantics();
      await _open(t, '/today');
      expect(fresh(), findsOneWidget);
      await t.tap(find.text('Reminders'));
      await t.pumpAndSettle();
      expect(find.text('10:30 AM'), findsOneWidget);
      await t.tap(find.text('Today').last);
      await t.pumpAndSettle();
      expect(fresh(), findsNothing);
      await t.tap(find.text('Reminders'));
      await t.pumpAndSettle();
      await t.tap(find.text('Confirm the dentist'));
      await t.pumpAndSettle();
      expect(find.text('Tomorrow, 10:00 AM'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('go once their task is done, down to none', (t) async {
      await _open(t, '/reminders');
      await t.tap(find.text('Water the balcony plants'));
      await t.pumpAndSettle();
      await t.tap(find.text('Already done'));
      await t.pumpAndSettle();
      expect(find.text('Water the balcony plants'), findsNothing);
      final s = _state(t);
      s.agenda.forEach(s.remove);
      await t.pumpAndSettle();
      expect(find.text('Nothing here'), findsOneWidget);
      await t.tap(find.text('Agenda'));
      await t.pumpAndSettle();
      expect(find.text('Nothing here'), findsOneWidget);
      await t.tap(find.text('Today'));
      await t.pumpAndSettle();
      expect(find.text('Nothing in progress'), findsOneWidget);
      expect(find.text('Go to Agenda'), findsNothing);
      await t.tap(find.text('Write something down'));
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
    });
  });

  group('what is written', () {
    String yesterday() =>
        DateUtils.addDaysToDate(today, -1).toIso8601String().substring(0, 10);

    test('comes back as it was', () {
      final before = SampleState(sample: false);
      final task = AgendaItem(
        'Water the plants',
        day: today,
        time: const TimeOfDay(hour: 23, minute: 30),
        note: 'Both of them',
        steps: [SampleStep('Fill the can', done: true), SampleStep('Pour')],
      );
      before
        ..capture(task)
        ..capture(AgendaItem('Gone'))
        ..capture(AgendaItem('An idea'))
        ..themeMode = ThemeMode.dark
        ..locale = const Locale('es')
        ..begin(task);
      before.remove(before.agenda[1]);
      final after = SampleState(sample: false, saved: before.encode());
      expect(after.restored, isTrue);
      expect(after.encode(), before.encode());
      expect(
        [for (final item in after.agenda) item.title],
        ['Water the plants', 'An idea'],
      );
      expect(after.current.id, task.id);
      expect(after.current.seed, task.seed);
      expect(after.nextStep, 'Pour');
      // Nothing starts by itself.
      expect(after.running, isFalse);
    });

    test('leaves yesterday behind', () {
      final before = SampleState(sample: false);
      final other = AgendaItem('Water', day: today);
      final task = AgendaItem('Call', day: today);
      before
        ..capture(other)
        ..capture(task)
        ..setDone(other, true)
        ..begin(task)
        ..completeStep();
      expect(before.behind, [other]);
      expect(before.finished, isTrue);
      final saved = before.encode().replaceAll(
        RegExp(r'"doneOn":"[^"]+"'),
        '"doneOn":"${yesterday()}"',
      );
      final after = SampleState(sample: false, saved: saved);
      expect(after.behind, isEmpty);
      expect(after.finished, isFalse);
      expect([for (final item in after.agenda) item.done], [true, true]);
    });

    testWidgets('is kept after a change', (t) async {
      final written = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(savedChannel, (
        call,
      ) async {
        if (call.method == 'write') written.add(call.arguments as String);
        return null;
      });
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          savedChannel,
          null,
        ),
      );
      await _open(t, '/today', sample: false);
      _state(t).capture(AgendaItem('Buy bread'));
      await t.pump();
      expect(written.single, contains('Buy bread'));
    });

    testWidgets('that cannot be read is set aside, not written over', (
      t,
    ) async {
      final calls = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(savedChannel, (
        call,
      ) async {
        calls.add(call.method);
        return null;
      });
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          savedChannel,
          null,
        ),
      );
      await t.pumpWidget(
        const PrototypeApp(
          initialRoute: '/today',
          sample: false,
          saved: (text: '{"version":1,', writable: true),
        ),
      );
      await t.pumpAndSettle();
      expect(calls, ['setAside']);
      expect(_state(t).agenda, isEmpty);
    });
  });

  group('a reminder', () {
    // What someone wrote has no translation, and is not missing one.
    tearDown(missingStrings.clear);

    AgendaItem task({int minute = 30}) => AgendaItem(
      'Call the bank',
      day: tomorrow,
      time: TimeOfDay(hour: 9, minute: minute),
      remind: true,
      steps: [SampleStep('Find the number')],
    );

    Map<String, Object?> plan(SampleState s, [String language = 'en']) =>
        jsonDecode(reminderPlan(s, language)) as Map<String, Object?>;

    Map<String, Object?> first(SampleState s, [String language = 'en']) =>
        (plan(s, language)['coming'] as List).single as Map<String, Object?>;

    test('says its task and where it was left', () {
      final item = task()..steps.add(SampleStep('Ask about the card'));
      final s = SampleState(sample: false)..capture(item);
      (Object?, Object?, Object?) said([String language = 'en']) {
        final {'title': title, 'awake': awake} = first(s, language);
        return (title, first(s, language)['body'], awake);
      }

      expect(said(), ('Call the bank', 'First step: Find the number', true));
      expect(said('es').$2, 'Primer paso: Find the number');
      s.toggle(item, item.steps.first);
      expect(said(), (
        'Call the bank',
        'You left off at: Ask about the card',
        false,
      ));
      expect(said('es').$2, 'Te quedaste en: Ask about the card');
      // Without steps its name is enough.
      item.steps.clear();
      expect(said(), ('Call the bank', null, true));
    });

    test('keeps its task to itself if asked to', () {
      final item = task()..steps.add(SampleStep('Ask about the card'));
      final s = SampleState(sample: false)
        ..capture(item)
        ..taskInNotifications = false;
      expect(first(s)['title'], 'A task is waiting');
      expect(first(s, 'es')['title'], 'Te espera una tarea');
      s.toggle(item, item.steps.first);
      expect(first(s)['title'], 'Your task is where you left it');
      expect(first(s, 'es')['title'], 'Tu tarea sigue donde la dejaste');
      expect(first(s), isNot(contains('body')));
    });

    test('is put off without changing the hour of its task', () {
      final item = task(), hour = item.time;
      final s = SampleState(sample: false)..capture(item);
      final at = item.at.add(const Duration(hours: 1));
      s.putOff({item.id: at, 'gone': at});
      expect(item.time, hour);
      expect(first(s)['hour'], 10);
      final again = SampleState(sample: false, saved: s.encode());
      expect(again.coming.single.remindAt, at);
      // Another hour for the task is another reminder.
      s.plan(
        item,
        day: item.day,
        time: const TimeOfDay(hour: 12, minute: 0),
        remind: true,
      );
      expect(first(s)['hour'], 12);
    });

    testWidgets('put off while closed is not undone', (t) async {
      final item = task();
      final saved = (SampleState(sample: false)..capture(item)).encode();
      final at = item.at.add(const Duration(hours: 1));
      var later = {item.id: at.toIso8601String()};
      final calls = _phone(
        later: () {
          final taken = later;
          later = {};
          return taken;
        },
      );
      Object? hour() =>
          ((jsonDecode(
                    calls.lastWhere((c) => c.method == 'schedule').arguments
                        as String,
                  ) as Map)['coming']
                  as List)
              .single['hour'];
      await t.pumpWidget(
        PrototypeApp(
          initialRoute: '/reminders',
          welcomed: true,
          sample: false,
          saved: (text: saved, writable: true),
        ),
      );
      await t.pumpAndSettle();
      expect(calls.first.method, 'takeLater');
      expect(calls.where((c) => c.method == 'schedule'), hasLength(1));
      expect(hour(), 10);
      expect(find.textContaining('10:30'), findsOneWidget);

      // And while it is open.
      later = {item.id: at.add(const Duration(hours: 1)).toIso8601String()};
      await t.binding.defaultBinaryMessenger.handlePlatformMessage(
        remindersChannel.name,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('later')),
        null,
      );
      await t.pumpAndSettle();
      expect(hour(), 11);
      expect(find.textContaining('11:30'), findsOneWidget);
    });

    test('goes with its task', () {
      final item = task();
      final s = SampleState(sample: false)..capture(item);
      expect(s.coming, [item]);
      s.setDone(item, true);
      expect(plan(s)['coming'], isEmpty);
    });

    test('is not set for an hour that is gone', () {
      final item = AgendaItem(
        'Late',
        day: DateUtils.addDaysToDate(today, -1),
        time: const TimeOfDay(hour: 9, minute: 0),
        remind: true,
      );
      final s = SampleState(sample: false)..capture(item);
      expect(item.remind, isFalse);
      expect(s.came, isEmpty);
    });

    testWidgets('is sent to the phone', (t) async {
      final calls = _phone();
      await _open(t, '/today', sample: false);
      calls.clear();
      _state(t).capture(task());
      await t.pump();
      expect(calls.single.method, 'schedule');
      expect(calls.single.arguments, contains('Call the bank'));
    });

    testWidgets('opens its task when tapped, from closed or not', (t) async {
      final item = task();
      final saved = (SampleState(sample: false)..capture(item)).encode();
      for (final closed in [true, false]) {
        String? tapped = closed ? item.id : null;
        _phone(
          opened: () {
            final id = tapped;
            tapped = null;
            return id;
          },
        );
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(
          PrototypeApp(
            welcomed: true,
            sample: false,
            saved: (text: saved, writable: true),
          ),
        );
        await t.pumpAndSettle();
        if (!closed) {
          expect(find.text('Call the bank'), findsNothing);
          tapped = item.id;
          await t.binding.defaultBinaryMessenger.handlePlatformMessage(
            remindersChannel.name,
            const StandardMethodCodec().encodeMethodCall(
              const MethodCall('opened'),
            ),
            null,
          );
          await t.pumpAndSettle();
        }
        expect(find.text('Call the bank'), findsOneWidget);
        await t.tap(find.byTooltip('Close'));
        await t.pumpAndSettle();
        expect(find.text('Nothing in progress'), findsOneWidget);
      }
    });

    testWidgets('asks the phone first, and says when it cannot', (t) async {
      var allowed = false;
      final calls = _phone(allowed: () => allowed);
      await _open(t, '/agenda');
      await t.tap(find.text('Buy printer paper'));
      await t.pumpAndSettle();
      await t.tap(find.text('Add a date'));
      await t.pumpAndSettle();
      final row = t.getRect(find.text('Remind me'));
      await t.tap(find.text('Remind me'));
      await t.pumpAndSettle();
      expect(calls.map((c) => c.method), contains('ask'));
      expect(
        t.getSemantics(find.text('Allow notifications')),
        isSemantics(isButton: true),
      );
      // The same row, so nothing moves.
      expect(t.getRect(find.text('Allow notifications')).top, row.top);
      await t.tap(find.text('Allow notifications'));
      expect(calls.last.method, 'openSettings');

      // Back from there with it allowed.
      allowed = true;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(t.widget<StrandSwitch>(find.byType(StrandSwitch)).value, isTrue);
    });
  });

  testWidgets('without the sample data the app starts empty', (t) async {
    for (final language in ['en', 'es']) {
      await t.pumpWidget(const SizedBox());
      await _open(t, '/', sample: false, language: language);
      final s = _state(t);
      expect(s.agenda, isEmpty);
      expect(s.unseen, isFalse);
      // The real day, without the year.
      final now = DateTime.now();
      expect(today, DateTime(now.year, now.month, now.day));
      await t.pumpWidget(const SizedBox());
      await _open(t, '/today', sample: false, language: language);
      final date = t.element(find.byType(StrandToday)).date(today);
      expect(find.text(date), findsOneWidget);
      expect(date, contains('${now.day}'));
      expect(date, isNot(contains('${now.year}')));
    }
    expect(missingStrings, isEmpty);
  });

  testWidgets('without a first step, the tutorial waits in Today', (t) async {
    await _open(t, '/first-step', sample: false);
    expect(find.text('What you write stays on your phone.'), findsOneWidget);
    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    final s = _state(t);
    expect(find.text('Get to know yThread'), findsOneWidget);
    expect(s.running, isFalse);
    Future<void> tap(String text) async {
      await t.tap(find.text(text));
      await t.pumpAndSettle();
    }

    await tap('Start');
    expect(find.text('Tap “Step done” below'), findsOneWidget);
    await tap('Step done');
    // Each step can be done as it says, and the tutorial waits meanwhile.
    expect(find.text('Write something down with the +'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Write something down'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Buy bread');
    await tap('Keep it');
    await tap('Step done');
    expect(find.text('See what “I’m stuck” offers'), findsOneWidget);
    await tap('I’m stuck');
    await tap('Just look, nothing else');
    await tap('Step done');
    expect(find.text('See what “I’m stuck” offers'), findsOneWidget);
    await tap('Step done');
    expect(find.text('Finished'), findsOneWidget);
    expect(_item(t, 'Get to know yThread').done, isTrue);
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('Settings starts the tutorial from its beginning', (t) async {
    await _open(t, '/agenda');
    for (final again in [false, true]) {
      if (again) {
        await t.tap(find.text('Step done'));
        await t.pumpAndSettle();
        await t.tap(find.text('Reminders'));
        await t.pumpAndSettle();
      }
      await t.tap(find.byTooltip('Settings').hitTestable());
      await t.pumpAndSettle();
      final row = find.text('Start the tutorial');
      await t.scrollUntilVisible(
        row,
        300,
        scrollable: find.descendant(
          of: find.byType(StrandSettings),
          matching: find.byType(Scrollable),
        ),
      );
      await t.tap(row);
      await t.pumpAndSettle();
      expect(find.text('Tap “Step done” below').hitTestable(), findsOneWidget);
      // There is only ever one, and what was in progress is kept.
      expect(_item(t, 'Get to know yThread').stepsDone, 0);
      expect(_item(t, 'Renew passport').stepsDone, 1);
    }
    await t.pump(const Duration(seconds: 7));
  });

  testWidgets('Settings leads to privacy and to the licenses', (t) async {
    await _open(t, '/settings', size: const Size(412, 2000));
    await t.tap(find.text('What you write stays on your phone'));
    await t.pumpAndSettle();
    expect(find.text('yThread does not use the internet'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.text('Licenses'));
    await t.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text('yThread'), findsWidgets);
  });

  testWidgets('what is written first is the only task', (t) async {
    await _open(t, '/first-step', sample: false);
    await t.enterText(find.byType(TextField), 'Open the book');
    await t.tap(find.text('Start'));
    await t.pumpAndSettle();
    final s = _state(t);
    expect([for (final item in s.agenda) item.title], ['Open the book']);
    expect(s.running, isTrue);
    await t.tap(find.text('Step done'));
    await t.pumpAndSettle();
    expect(find.text('Finished'), findsOneWidget);
    expect(find.text('Write something down'), findsOneWidget);
    // An idea is not for today, so it waits in Agenda.
    s.capture(AgendaItem('Buy bread'));
    await t.pumpAndSettle();
    expect(find.text('Go to Agenda'), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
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
      await t.drag(find.byType(StrandAgenda), const Offset(0, -2000));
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
    await t.pumpWidget(const PrototypeApp(sample: true));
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
    await t.pumpWidget(const PrototypeApp(sample: true));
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
    await t.pumpWidget(const PrototypeApp(sample: true));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Skip'), findsNothing);
    await t.tapAt(const Offset(200, 300));
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    expect(find.text('Skip').hitTestable(), findsOneWidget);
  });

  testWidgets('a tap skips the loading of later launches', (t) async {
    for (final ms in [100, 1200]) {
      await t.pumpWidget(
        PrototypeApp(key: UniqueKey(), welcomed: true, sample: true),
      );
      await t.pump(Duration(milliseconds: ms));
      final middle = t.getCenter(find.byType(StrandLoading));
      await t.tapAt(middle);
      await t.pump(const Duration(milliseconds: 50));
      // A second tap neither opens it again nor lands on Today.
      await t.tapAt(middle);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(StrandLoading), findsNothing, reason: '$ms');
      expect(find.text('Resume').hitTestable(), findsOneWidget);
      // What was left of the loading does not open anything either.
      await t.pump(const Duration(seconds: 4));
      expect(find.byType(StrandShell, skipOffstage: false), findsOneWidget);
      expect(_state(t).running, isFalse);
    }
  });

  testWidgets('the theme is only made when it changes', (t) async {
    await _open(t, '/settings');
    ThemeData theme() => Theme.of(t.element(find.byType(StrandSettings)));
    final light = theme();
    final s = _state(t);
    s.start();
    await t.pumpAndSettle();
    expect(theme(), same(light));
    // The very first change counts.
    await t.tap(find.text('Dark'));
    await t.pumpAndSettle();
    final dark = theme();
    expect(dark.brightness, Brightness.dark);
    s.pause();
    await t.pumpAndSettle();
    expect(theme(), same(dark));
    await t.tap(find.text('Light'));
    await t.pumpAndSettle();
    expect(theme().brightness, Brightness.light);
  });

  testWidgets('later launches show the name and open Today', (t) async {
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    for (final still in [false, true]) {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: still);
      await t.pumpWidget(
        PrototypeApp(key: UniqueKey(), welcomed: true, sample: true),
      );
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
        '$n mark': (c.mark, c.ground),
        '$n mark on sheet': (c.mark, c.raised),
        '$n mark on wash': (c.mark, c.wash),
        '$n empty': (c.empty, c.ground),
        '$n empty on sheet': (c.empty, c.raised),
        '$n branch': (c.branch, c.ground),
        '$n button': (c.onAction, c.action),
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
    // Lines, not text.
    for (final c in [StrandColors.light, StrandColors.dark]) {
      for (final line in [c.thread, c.loose]) {
        expect(_contrast(line, c.ground), greaterThan(3));
        expect(_contrast(line, c.raised), greaterThan(3));
      }
    }
  });
}
