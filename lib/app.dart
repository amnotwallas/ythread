import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'directions/strand/strand.dart';
import 'directions/strand/strand_task.dart';
import 'prototype/reminders.dart';
import 'prototype/review_home.dart';
import 'prototype/sample_state.dart';
import 'prototype/saved.dart';
import 'prototype/strings.dart';

/// Every screen is addressable by name, such as `/today` or `/focus`. `/` opens
/// the app, with the welcome unless it was already seen, and `/review` lists
/// all screens when [allScreens] is on.
class PrototypeApp extends StatefulWidget {
  const PrototypeApp({
    super.key,
    this.initialRoute,
    this.welcomed = false,
    this.sample = sampleData,
    this.saved = nothingSaved,
  });
  final String? initialRoute;
  final bool welcomed, sample;

  /// What an earlier launch kept.
  final Saved saved;

  @override
  State<PrototypeApp> createState() => _PrototypeAppState();
}

class _PrototypeAppState extends State<PrototypeApp>
    with WidgetsBindingObserver {
  late final state = SampleState(
    sample: widget.sample,
    saved: widget.saved.text,
  );

  /// The sample data is never kept, and nothing is written over what could not
  /// be read.
  late bool _keeps = !widget.sample && widget.saved.writable;
  late String _kept;
  String? _planned;
  bool _keeping = false;

  /// Waits for what changes on screen with the time alone.
  Timer? _clock;

  final _navigator = GlobalKey<NavigatorState>();
  late (ThemeMode, Locale?) _shown;

  // Made once: a theme takes longer to make than a screen to draw.
  static ThemeData _theme(Brightness brightness) => ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'AtkinsonNext',
  );
  static final _light = _theme(Brightness.light);
  static final _dark = _theme(Brightness.dark);

  @override
  void initState() {
    super.initState();
    _shown = (state.themeMode, state.locale);
    state.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
    if (!state.restored && _keeps) {
      unawaited(setSavedAside().then((done) => _keeps = done));
    }
    _kept = state.encode();
    unawaited(_catchUp());
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(onReminders(open: _open, later: _catchUp)),
    );
  }

  /// Learns what was put off without the app before planning again, or the plan
  /// would undo it.
  Future<void> _catchUp() async {
    final later = _keeps ? await takePutOff() : const <String, DateTime>{};
    if (!mounted) return;
    _planned = null;
    if (later.isNotEmpty) state.putOff(later);
    state.refresh();
  }

  /// Shows the task of a reminder someone tapped, over whatever they were doing.
  void _open(String id) {
    final item = state.agenda
        .where((item) => item.id == id && !item.removed)
        .firstOrNull;
    final navigator = _navigator.currentState;
    if (item == null || navigator == null) return;
    void today() => unawaited(
      navigator.pushAndRemoveUntil(
        _route(const RouteSettings(name: '/today')),
        (_) => false,
      ),
    );
    // Still opening, which would replace the task with Today once it is done.
    String? top;
    navigator.popUntil((route) {
      top = route.settings.name;
      return true;
    });
    if (top == '/') today();
    state.update(() => item.seen = true);
    unawaited(openStrandTask(navigator.context, item, openToday: today));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle != AppLifecycleState.resumed) return;
    // The phone's settings or its clock may have changed meanwhile.
    unawaited(_catchUp());
  }

  @override
  void didChangeLocales(List<Locale>? locales) => _keep();

  /// Once for everything that changed together.
  void _keep() {
    if (!_keeps || _keeping) return;
    _keeping = true;
    scheduleMicrotask(() {
      _keeping = false;
      if (!mounted) return;
      final now = state.encode();
      if (now != _kept) {
        _kept = now;
        unawaited(writeSaved(now));
      }
      final plan = reminderPlan(
        state,
        (state.locale ?? WidgetsBinding.instance.platformDispatcher.locale)
            .languageCode,
      );
      if (plan != _planned) {
        _planned = plan;
        unawaited(scheduleReminders(plan));
      }
      _clock?.cancel();
      // A moment late, so it has certainly come.
      _clock = Timer(
        state.nextChange.difference(DateTime.now()) +
            const Duration(seconds: 1),
        state.refresh,
      );
    });
  }

  /// Everything else is drawn again by whoever shows it, through [SampleScope].
  void _changed() {
    _keep();
    final now = (state.themeMode, state.locale);
    if (now != _shown) setState(() => _shown = now);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    state.dispose();
    super.dispose();
  }

  Route<void> _route(RouteSettings settings) {
    var name = settings.name!.substring(1);
    if (name.isEmpty) name = widget.welcomed ? 'loading' : 'first-launch';
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => allScreens && name == 'review'
          ? const ReviewHome()
          : StrandTheme(child: strandScreen(name)),
    );
  }

  /// Screens that are normally pushed get their parent underneath, so a direct
  /// launch still has a working back button.
  List<Route<void>> _initialRoutes(String name) => [
    if (const ['/settings', '/privacy', '/overwhelmed', '/task'].contains(name))
      _route(const RouteSettings(name: '/today')),
    _route(RouteSettings(name: name)),
  ];

  @override
  Widget build(BuildContext context) => SampleScope(
    state: state,
    child: MaterialApp(
      navigatorKey: _navigator,
      title: 'yThread',
      debugShowCheckedModeBanner: false,
      locale: state.locale,
      supportedLocales: [for (final l in languages.keys) Locale(l)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: state.themeMode,
      theme: _light,
      darkTheme: _dark,
      initialRoute: widget.initialRoute,
      onGenerateInitialRoutes: _initialRoutes,
      onGenerateRoute: _route,
    ),
  );
}
