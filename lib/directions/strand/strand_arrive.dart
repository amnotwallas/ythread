import 'package:flutter/material.dart';

import 'strand_opening.dart';

/// Tells what is inside a place how far it has settled since someone went to
/// it. What it says appears at once; its thread takes shape from the part all
/// places share, which never leaves.
class Arrive extends InheritedWidget {
  const Arrive({super.key, required this.clock, required super.child});

  /// Seconds since the place was opened.
  final Animation<double> clock;

  // In seconds. Everything has settled at [settled].
  static const settled = 1.0;
  static const _gone = .11;
  static const _words = (from: .07, to: .2);
  static const _falls = .3;
  static const _loops = .28;

  /// In Today the thread turns a corner and comes back before it goes on.
  static const _trail = (from: .06, to: .2);
  static const _ahead = (from: .19, to: .42);
  static const _looksOut = (from: .3, to: .8);
  static const detour = .17;

  /// The thread has the same shape in every place down to here.
  static const _shared = 190.0;

  static Arrive? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Arrive>();

  /// Shows [child] when the words of its place show.
  static Widget fade(BuildContext context, Widget child) =>
      switch (of(context)) {
        null => child,
        final arrive => FadeTransition(
          opacity: arrive.clock.drive(Animatable.fromCallback(words)),
          child: child,
        ),
      };

  static double leaving(double t) => 1 - span(t, 0, _gone);
  static double words(double t) => span(t, _words.from, _words.to);
  static double trail(double t) => span(t, _trail.from, _trail.to);
  static double ahead(double t) => span(t, _ahead.from, _ahead.to);
  static double looksOut(double t) => ease(t, _looksOut.from, _looksOut.to);

  /// How far down a screen of this [height] the thread has got.
  static double front(double t, double height) =>
      mix(_shared, height, span(t, 0, _falls));

  /// How far a knot at [y] has formed. It starts when the thread gets there.
  static double knot(double t, double y, double height) {
    final from = _falls * span(y, _shared, height);
    return ease(t, from, from + _loops);
  }

  @override
  bool updateShouldNotify(Arrive old) => old.clock != clock;
}
