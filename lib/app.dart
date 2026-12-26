import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'directions/block/block.dart';
import 'directions/strand/strand.dart';
import 'prototype/platform.dart';
import 'prototype/review_home.dart';
import 'prototype/sample_state.dart';
import 'prototype/strings.dart';

/// Hosts both design directions. Screens are addressable as `/a/today`,
/// `/b/focus` and so on, so each can be opened directly. `/` opens the chosen
/// direction as on a first launch, and `/review` lists every screen.
class PrototypeApp extends StatefulWidget {
  const PrototypeApp({super.key, this.initialRoute});
  final String? initialRoute;

  @override
  State<PrototypeApp> createState() => _PrototypeAppState();
}

class _PrototypeAppState extends State<PrototypeApp> {
  final state = SampleState();

  Route<void> _route(RouteSettings settings) {
    final parts = Uri.parse(settings.name ?? '/').pathSegments;
    final direction = parts.isEmpty ? 'a' : parts.first;
    final screen = parts.isEmpty
        ? 'first-launch'
        : parts.length > 1
        ? parts[1]
        : 'today';
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => switch (direction) {
        'a' => StrandTheme(child: strandScreen(screen)),
        // Only the chosen direction is translated.
        'b' => Localizations.override(
          context: context,
          locale: const Locale('en'),
          child: BlockTheme(child: blockScreen(screen)),
        ),
        _ => const ReviewHome(),
      },
    );
  }

  /// Screens that are normally pushed get their parent underneath, so a direct
  /// launch still has a working back button.
  List<Route<void>> _initialRoutes(String name) {
    final parts = Uri.parse(name).pathSegments;
    final pushed =
        parts.length > 1 &&
        const {'settings', 'overwhelmed'}.contains(parts[1]);
    return [
      if (pushed) _route(RouteSettings(name: '/${parts.first}/today')),
      _route(RouteSettings(name: name)),
    ];
  }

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
