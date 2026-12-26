import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import 'strand_arrive.dart';
import 'strand_live_snail.dart';
import 'strand_opening.dart';
import 'strand_snail.dart';
import 'strand_style.dart';
import 'strand_thread.dart';

/// Seconds since the gesture began, and the mood it began from.
typedef _Gesture = SnailMood Function(double t, SnailMood from);

/// Where the snail is along its path, from 0 to 1. The front of its body leads
/// and the shell catches up. [loop] is how open the loop ahead of it is.
typedef SnailPlace = ({double front, double shell, double loop});

/// The thread as the snail's path: behind it, the trail it left; ahead, the
/// loose thread it has not reached. It moves on when a step is finished and
/// answers a touch, and never moves by itself.
class SnailPath extends StatefulWidget {
  const SnailPath({
    super.key,
    required this.awake,
    required this.progress,
    required this.step,
    required this.more,
    required this.goesOn,
    this.into = straight,
    this.away = false,
  });

  /// Asleep in its shell while the task is paused.
  final bool awake;

  /// The share of steps that are done.
  final double progress;

  /// Changes when a step is completed; null when there is nothing to undo.
  final Object? step;

  /// Whether steps remain after this one.
  final bool more;

  /// Whether anything comes after the task.
  final bool goesOn;

  /// Where the thread meets what comes after.
  final ThreadJoint into;

  static const ThreadJoint straight = (x: 0, slope: 0);

  /// Still on its way here, so nothing shows yet.
  final bool away;

  /// Below the snail, for the thread to come back to its side.
  static const _back = 90.0;
  static const _corner = 84.0;
  static const minHeight = _corner + _back;

  @override
  State<SnailPath> createState() => SnailPathState();
}

class SnailPathState extends State<SnailPath> with TickerProviderStateMixin {
  late final _c = AnimationController.unbounded(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _gesture = null;
    });
  _Gesture? _gesture;
  late SnailMood _from = _rest;

  late final _walk = AnimationController.unbounded(vsync: this);
  late SnailPlace _to = _goal, _start = _goal;
  bool _strides = false;
  double _leaned = 0;

  SnailPlace get _goal => (
    front: widget.progress,
    shell: widget.progress,
    loop: widget.more ? 1 : 0,
  );

  static SnailMood _still(bool awake) => (
    out: awake ? 1 : 0,
    low: 0,
    horns: awake ? 1 : 0,
    look: 0,
    swell: 0,
    roll: 0,
  );

  SnailMood get _rest => _still(widget.awake);

  /// Where it is and how, to go on from there.
  ({SnailPlace place, SnailMood mood}) get now => (place: _place, mood: _whole);

  SnailMood get _whole {
    final m = _mood;
    return (
      out: m.out,
      low: m.low + _low,
      horns: m.horns,
      look: m.look + _lean,
      swell: m.swell,
      roll: m.roll + _roll,
    );
  }

  SnailMood get _mood => _gesture?.call(_c.value, _from) ?? _rest;

  SnailPlace get _place {
    if (!_walk.isAnimating) return _to;
    final t = _walk.value;
    final (lead, follow) = _strides
        ? (ease(t, .25, 2.95), ease(t, .57, 3.35))
        : (ease(t, 0, 1.6), ease(t, 0, 1.6));
    return (
      front: mix(_start.front, _to.front, lead),
      shell: mix(_start.shell, _to.shell, follow),
      loop: mix(_start.loop, _to.loop, follow),
    );
  }

  /// Reaches forward to walk, and nods once on arrival.
  double get _low {
    if (!_walk.isAnimating || !_strides) return 0;
    final t = _walk.value;
    return .8 * (ease(t, .05, 1.1) - ease(t, 2.3, 3.5));
  }

  /// The shell stays behind a little when it sets off, and settles at the end.
  double get _roll {
    if (!_walk.isAnimating || !_strides) return 0;
    final t = _walk.value;
    return .09 * (ease(t, .2, .9) - ease(t, .9, 2)) -
        .06 * (ease(t, 2.5, 3.2) - ease(t, 3.2, 4));
  }

  double get _lean {
    if (!_walk.isAnimating) return 0;
    final t = _walk.value;
    final settling = _leaned * (1 - ease(t, 0, .5));
    if (!_strides) return settling;
    return settling - .2 * (ease(t, 3.4, 3.95) - ease(t, 4, 4.75));
  }

  static void _run(AnimationController c, double seconds) => c
    ..value = 0
    ..animateTo(
      seconds,
      duration: Duration(milliseconds: (seconds * 1000).round()),
    );

  void _play(_Gesture gesture, double seconds, SnailMood from) {
    _from = from;
    _gesture = gesture;
    _run(_c, seconds);
  }

  void _touched(TapUpDetails tap) {
    // One answer at a time: tapping again does not hurry it.
    if (widget.away || _gesture != null || _walk.isAnimating) return;
    if (reduceMotion(context)) return;
    final snail = SnailRoute(context.size!, _place).snail;
    if (!snail.inflate(6).contains(tap.localPosition)) return;
    widget.awake ? _play(_hide, 4.5, _rest) : _play(_peek, 3.8, _rest);
  }

  @override
  void didUpdateWidget(SnailPath oldWidget) {
    super.didUpdateWidget(oldWidget);
    final place = _place, lean = _lean;
    final moves = _goal != _to;
    if (reduceMotion(context)) {
      _walk.stop();
      _c.stop();
      _gesture = null;
      _to = _goal;
      return;
    }
    final onward = widget.progress > oldWidget.progress;
    if (moves) {
      _strides = onward && oldWidget.awake;
      _start = place;
      _leaned = lean;
      _to = _goal;
      _run(_walk, _strides ? 4.75 : 1.6);
    }
    if (oldWidget.awake != widget.awake) {
      // The buttons win: leave from wherever the last gesture had got to.
      final now = _gesture?.call(_c.value, _from) ?? _still(oldWidget.awake);
      if (widget.awake) {
        _play(_wake, 2.2, now);
      } else if (moves && _strides) {
        // The task is finished: arrive first, then rest.
        _play((t, from) => _sleep(t - 3.4, from), 5.3, now);
      } else {
        _play(_sleep, 1.9, now);
      }
    } else if (widget.awake &&
        !moves &&
        _gesture == null &&
        widget.step != null &&
        !identical(oldWidget.step, widget.step)) {
      _play(_nod, 1.35, _rest);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _walk.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.away) return const SizedBox.expand();
    final arrive = Arrive.of(context);
    return GestureDetector(
      // A small answer, not an action, so screen readers skip it.
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTapUp: _touched,
      child: AnimatedBuilder(
        animation: Listenable.merge([_c, _walk, ?arrive?.clock]),
        builder: (context, _) {
          final m = _whole;
          final t = arrive?.clock.value ?? Arrive.settled;
          // It looks out once it is there.
          final out = Arrive.looksOut(t);
          return CustomPaint(
            size: Size.infinite,
            painter: SnailPathPainter(
              StrandColors.of(context),
              _place,
              (
                out: m.out * out,
                low: m.low,
                horns: m.horns * out,
                look: m.look,
                swell: m.swell,
                roll: m.roll,
              ),
              goesOn: widget.goesOn,
              into: widget.into,
              since: t,
            ),
          );
        },
      ),
    );
  }
}

/// Measures of the path for one size.
class SnailRoute {
  SnailRoute(this.size, SnailPlace place)
    : y = size.height - SnailPath._back,
      right = math.min(size.width, 620) - 390 {
    front = mix(_first, _last, place.front);
    shell = mix(_first, _last, place.shell);
  }

  final Size size;

  /// The ground the snail walks on, and how much wider than 390 it is.
  final double y, right;
  late final double front, shell;

  /// The first stop leaves the whole snail on the straight.
  static const _first = 128.0;
  double get _last => 300 + right;

  /// Only the loop changes the thread ahead, and only while a step ends.
  static (Size, double, ThreadJoint, LooseThread)? _drawn;

  LooseThread ahead(double loop, [ThreadJoint into = SnailPath.straight]) {
    if (_drawn case (final s, final l, final i, final thread)
        when s == size && l == loop && i == into) {
      return thread;
    }
    final r = right, m = r / 2;
    final thread = LooseThread([
      for (final x in const [84.0, 94.0, 106.0]) Offset(x, y),
      Offset(170 + r * .3, y - 1),
      Offset(230 + r * .5, y - 2),
      Offset(290 + r * .8, y - 3),
      Offset(338 + r, y - 4),
      Offset(366 + r, y + 8),
      Offset(352 + r, y + 42),
      Offset(312 + r, y + 54),
      Offset(276 + r * .75, y + 50),
      // The loop, and the plain line it leaves once pulled straight.
      for (final (i, o) in const [
        Offset(244, 58),
        Offset(216, 53),
        Offset(190, 40),
        Offset(186, 20),
        Offset(205, 11),
        Offset(222, 21),
        Offset(214, 42),
        Offset(186, 59),
      ].indexed)
        Offset.lerp(Offset(244 - i * 58 / 7, 54), o, loop)! + Offset(m, y),
      Offset(146 + r * .25, y + 54),
      Offset(100, y + 44),
      Offset(56, y + 48),
      Offset(threadX + 1 + into.x * .5, y + 68),
      for (final d in const [-10.0, 0.0, 10.0])
        Offset(threadX + into.x + into.slope * d, y + SnailPath._back + d),
    ]);
    _drawn = (size, loop, into, thread);
    return thread;
  }

  /// Leaves out the loose thread on the ground up to [x]. The trail took its
  /// place there, and the two would show as a double line.
  void passed(Canvas canvas, double x) => canvas.clipRect(
    Rect.fromLTRB(0, y - 10, x, y + 4),
    clipOp: ui.ClipOp.difference,
  );

  /// Down the side and around the corner, to where the ground is level.
  late final List<Offset> down = () {
    const corner = SnailPath._corner;
    return [
      for (var d = 0.0; d < y - corner; d += 8) Offset(threadX, d),
      for (var i = 0; i < 30; i++)
        () {
          final t = i / 30, u = 1 - t;
          return Offset(threadX, y - corner) * (u * u * u) +
              Offset(threadX, y - corner / 3) * (3 * u * u * t) +
              Offset(threadX + 22, y) * (3 * u * t * t) +
              Offset(level, y) * (t * t * t);
        }(),
    ];
  }();

  static const level = threadX + 64;

  Rect get snail => Rect.fromLTRB(
    shell - 34,
    y - Snail.height * SnailPathPainter.scale,
    front + 60,
    y + 6,
  );
}

class SnailPathPainter extends CustomPainter {
  SnailPathPainter(
    this.c,
    this.place,
    this.mood, {
    required this.goesOn,
    this.into = SnailPath.straight,
    this.since = Arrive.settled,
  });

  /// Seconds since someone came to Today.
  final double since;
  final StrandColors c;
  final SnailPlace place;
  final SnailMood mood;
  final bool goesOn;
  final ThreadJoint into;

  static const scale = .4;
  static const thread = 2.5;

  /// Where the snail is drawn, for a painter of this [size].
  Rect snail(Size size) => SnailRoute(size, place).snail;

  Path _trail(SnailRoute at) {
    final y = at.y, end = at.front + 20;
    final line = <Offset>[
      ...at.down,
      for (var x = SnailRoute.level; x < end; x += 8) Offset(x, y),
      Offset(end, y),
    ];
    final shown = (line.length * Arrive.trail(since)).round();
    return Path()..addPolygon(line.sublist(0, shown), false);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final at = SnailRoute(size, place);
    if (goesOn) {
      canvas.save();
      at.passed(canvas, at.front);
      at
          .ahead(place.loop, into)
          .paint(canvas, c.loose, c.ground, shown: Arrive.ahead(since));
      canvas.restore();
    }
    canvas.drawPath(
      _trail(at),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thread
        ..color = c.thread,
    );
    // Its foot covers the end of the trail.
    if (Arrive.trail(since) < 1) return;
    canvas
      ..save()
      ..translate(at.front, at.y + thread / 2)
      // On its path the snail faces the way it goes.
      ..scale(-scale, scale)
      ..translate(-LiveSnail.shellX, -LiveSnail.ground);
    LiveSnail.paint(
      canvas,
      thread: c.thread,
      shell: c.branch,
      shellAt: LiveSnail.shellX + (at.front - at.shell) / scale,
      mood: mood,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(SnailPathPainter o) =>
      o.c != c ||
      o.place != place ||
      o.mood != mood ||
      o.goesOn != goesOn ||
      o.into != into ||
      o.since != since;
}

/// The shell gives a little under the finger.
double _press(double t) => -.022 * math.sin(math.pi * span(t, 0, .5));

SnailMood _pose({
  double out = 1,
  double horns = 1,
  double look = 0,
  double swell = 0,
  double roll = 0,
}) => (out: out, low: 0, horns: horns, look: look, swell: swell, roll: roll);

/// Comes out along the ground, feels around and then lifts its head.
SnailMood _wake(double t, SnailMood from) => _pose(
  out: mix(
    mix(from.out, math.max(from.out, .42), ease(t, .1, .95)),
    1,
    ease(t, .85, 2.2),
  ),
  horns: mix(from.horns, 1, ease(t, .7, 1.8)),
  look: from.look * (1 - ease(t, 0, .5)),
  swell: from.swell * (1 - ease(t, 0, .3)),
  roll: .05 * (ease(t, .05, .5) - ease(t, .5, 1.3)),
);

/// The horns go in first, then the head goes down and the rest follows.
SnailMood _sleep(double t, SnailMood from) => _pose(
  out: from.out * (1 - .5 * ease(t, .1, 1)) * (1 - ease(t, .7, 1.9)),
  horns: from.horns * (1 - ease(t, 0, .75)),
  look: from.look * (1 - ease(t, 0, .8)),
  swell: from.swell * (1 - ease(t, 0, .5)),
  roll: -.04 * (ease(t, 1, 1.4) - ease(t, 1.4, 1.9)),
);

/// Asleep: puts its head out, looks up, and goes back to sleep.
SnailMood _peek(double t, SnailMood _) => _pose(
  out: .36 * (ease(t, .1, 1) - ease(t, 2.9, 3.8)),
  horns: .75 * (ease(t, .6, 1.3) - ease(t, 2.6, 3.2)),
  look: .3 * (ease(t, 1.1, 1.7) - ease(t, 1.9, 2.6)),
  swell: _press(t),
);

/// Awake: draws into its shell, checks, and comes back out.
SnailMood _hide(double t, SnailMood _) => _pose(
  out: t < 1.4
      ? 1 - ease(t, .1, 1.25)
      : mix(.36 * ease(t, 1.5, 2.3), 1, ease(t, 3, 4.5)),
  horns: t < 1.4
      ? 1 - ease(t, 0, .6)
      : mix(.6 * ease(t, 1.9, 2.5), 1, ease(t, 3, 4.1)),
  look: .25 * (ease(t, 2.2, 2.7) - ease(t, 2.8, 3.4)),
  swell: _press(t),
  roll: -.05 * (ease(t, .6, 1.1) - ease(t, 1.1, 1.7)),
);

/// One nod, for a finished step that does not take it any further.
SnailMood _nod(double t, SnailMood _) =>
    _pose(look: -.28 * (ease(t, .1, .6) - ease(t, .65, 1.35)));
