import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'strand_live_snail.dart';
import 'strand_opening.dart';
import 'strand_snail.dart';
import 'strand_style.dart';

/// Where the shell rests in a place, and how big it is there.
typedef ShellPlace = ({Offset at, double scale});

/// Asks a place where its shell is. Null while it shows none.
class ShellPlaces {
  ValueGetter<ShellPlace?>? today, agenda;
}

/// Tells what is inside a place how far it has settled since someone went to
/// it. What it says appears at once; its thread takes shape from the part all
/// places share, which never leaves.
class Arrive extends InheritedWidget {
  const Arrive({
    super.key,
    required this.clock,
    required this.shells,
    required this.flies,
    required this.leaves,
    required super.child,
  });

  /// Seconds since the place was opened.
  final Animation<double> clock;
  final ShellPlaces shells;

  /// Whether the shell travels between this place and another.
  final bool flies;

  /// Whether this is the place being left.
  final bool leaves;

  // In seconds. Everything has settled at [settled].
  static const settled = 1.0;
  static const _gone = .11;
  static const _words = (from: .07, to: .2);
  static const _falls = .3;
  static const _loops = .28;
  static const _lands = .42;

  /// In Today the thread turns a corner and comes back before it goes on.
  static const _trail = (from: .06, to: .2);
  static const _ahead = (from: .19, to: .42);
  static const _looksOut = (from: .3, to: .8);
  static const detour = .17;

  /// The thread is the same in every place down to here.
  static const _shared = 190.0;

  static Arrive? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Arrive>();

  /// Whether the shell is drawn on its way, and so not in this place.
  bool get shellAway => flies && (leaves || clock.value < _lands);

  static double leaving(double t) => 1 - span(t, 0, _gone);
  static double words(double t) => span(t, _words.from, _words.to);
  static double trail(double t) => span(t, _trail.from, _trail.to);
  static double ahead(double t) => span(t, _ahead.from, _ahead.to);
  static double looksOut(double t) => ease(t, _looksOut.from, _looksOut.to);
  static double flight(double t) => ease(t, 0, _lands);

  /// How far down a screen of this [height] the thread has got.
  static double front(double t, double height) =>
      mix(_shared, height, span(t, 0, _falls));

  /// How far a knot at [y] has formed. It starts when the thread gets there.
  static double knot(double t, double y, double height) {
    final from = _falls * span(y, _shared, height);
    return ease(t, from, from + _loops);
  }

  @override
  bool updateShouldNotify(Arrive old) =>
      old.clock != clock || old.flies != flies || old.leaves != leaves;
}

/// The shell between Today and Agenda. It goes the way it came: back along its
/// trail and up the thread, or down again.
class ShellFlight {
  ShellFlight({
    required this.today,
    required this.agenda,
    required this.from,
    required this.to,
  });
  final ShellPlace today, agenda;

  /// 0 in Agenda, 1 in Today.
  final double from, to;

  double at(double t) => mix(from, to, Arrive.flight(t));
}

class ShellFlightPainter extends CustomPainter {
  ShellFlightPainter(this.c, this.clock, this.flight) : super(repaint: clock);
  final StrandColors c;
  final Animation<double> clock;
  final ShellFlight flight;

  late final _way = () {
    final top = flight.agenda.at.dy;
    final Offset(:dx, dy: y) = flight.today.at;
    return (Path()
          ..moveTo(threadX, top)
          ..lineTo(threadX, math.max(top, y - 84))
          ..cubicTo(threadX, y - 28, threadX + 22, y, threadX + 64, y)
          ..lineTo(math.max(threadX + 65, dx), y))
        .computeMetrics()
        .first;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (Arrive.flight(clock.value) == 1) return;
    final at = flight.at(clock.value);
    final spot = _way.getTangentForOffset(_way.length * at)!;
    final scale = mix(flight.agenda.scale, flight.today.scale, at);
    canvas
      ..save()
      ..translate(spot.position.dx, spot.position.dy)
      ..rotate(math.atan2(spot.vector.dy, spot.vector.dx))
      ..scale(-scale, scale)
      // On the way it comes down to the thread.
      ..translate(0, -mix(LiveSnail.back, 10, math.sin(math.pi * at)));
    Snail.shell(canvas, c.branch);
    canvas.restore();
  }

  @override
  bool shouldRepaint(ShellFlightPainter o) => o.c != c || o.flight != flight;
}
