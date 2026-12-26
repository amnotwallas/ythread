import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'directions/strand/strand.dart';
import 'prototype/platform.dart';
import 'prototype/review_home.dart';
import 'prototype/sample_state.dart';
import 'prototype/strings.dart';

/// Every screen is addressable by name, such as `/today` or `/focus`. `/` opens
/// the app as on a first launch, and `/review` lists all screens when
/// [allScreens] is on.
class PrototypeApp extends StatefulWidget {
  const PrototypeApp({super.key, this.initialRoute});
  final String? initialRoute;

  @override
  State<PrototypeApp> createState() => _PrototypeAppState();
}

class _PrototypeAppState extends State<PrototypeApp> {
  final state = SampleState();

  Route<void> _route(RouteSettings settings) {
    final name = settings.name!.substring(1);
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => allScreens && name == 'review'
          ? const ReviewHome()
          : StrandTheme(
              child: strandScreen(name.isEmpty ? 'first-launch' : name),
            ),
    );
  }

  /// Screens that are normally pushed get their parent underneath, so a direct
  /// launch still has a working back button.
  List<Route<void>> _initialRoutes(String name) => [
    if (name == '/settings' || name == '/overwhelmed')
      _route(const RouteSettings(name: '/today')),
    _route(RouteSettings(name: name)),
  ];

  @override
  Widget build(BuildContext context) => SampleScope(
    state: state,
    child: ListenableBuilder(
      listenable: state,
      builder: (_, _) => InboxCount(
        count: state.captures.length,
        child: MaterialApp(
          title: 'yThread',
          debugShowCheckedModeBanner: false,
          locale: state.locale,
          supportedLocales: [for (final l in languages.keys) Locale(l)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: state.themeMode,
          theme: ThemeData(useMaterial3: true, fontFamily: 'AtkinsonNext'),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            fontFamily: 'AtkinsonNext',
          ),
          initialRoute: widget.initialRoute,
          onGenerateInitialRoutes: _initialRoutes,
          onGenerateRoute: _route,
        ),
      ),
    ),
  );
}
