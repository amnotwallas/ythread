import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'directions/strand/strand.dart';
import 'prototype/review_home.dart';
import 'prototype/sample_state.dart';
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
  });
  final String? initialRoute;
  final bool welcomed, sample;

  @override
  State<PrototypeApp> createState() => _PrototypeAppState();
}

class _PrototypeAppState extends State<PrototypeApp> {
  late final state = SampleState(sample: widget.sample);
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
  }

  /// Everything else is drawn again by whoever shows it, through [SampleScope].
  void _changed() {
    final now = (state.themeMode, state.locale);
    if (now != _shown) setState(() => _shown = now);
  }

  @override
  void dispose() {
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
