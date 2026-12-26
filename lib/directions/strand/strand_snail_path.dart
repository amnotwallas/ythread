import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import 'strand_arrive.dart';
import 'strand_opening.dart';
import 'strand_snail.dart';
import 'strand_style.dart';
import 'strand_thread.dart';

typedef SnailMood = ({double grow, double head, double tilt, double swell});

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

  /// Below the snail, for the thread to come back to its side.
  static const _back = 90.0;
  static const _corner = 84.0;
  static const minHeight = _corner + _back;

  @override
  State<SnailPath> createState() => _SnailPathState();
}

class _SnailPathState extends State<SnailPath> with TickerProviderStateMixin {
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

  static SnailMood _still(bool awake) =>
      (grow: awake ? 1 : 0, head: awake ? 1 : 0, tilt: 0, swell: 0);

  SnailMood get _rest => _still(widget.awake);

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

  /// Leans into the walk, and nods once on arrival.
  double get _lean {
    if (!_walk.isAnimating) return 0;
    final t = _walk.value;
    final settling = _leaned * (1 - ease(t, 0, .5));
    if (!_strides) return settling;
    return settling -
        .16 * (ease(t, .15, 1.05) - ease(t, 2.35, 3.35)) -
        .14 * (ease(t, 3.45, 3.95) - ease(t, 4, 4.75));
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
    if (_gesture != null || _walk.isAnimating || reduceMotion(context)) return;
    final snail = _Route(context.size!, _place).snail;
    if (!snail.inflate(6).contains(tap.localPosition)) return;
    widget.awake ? _play(_hide, 3.6, _rest) : _play(_peek, 3.4, _rest);
  }

  @override
  void didUpdateWidget(SnailPath old) {
    super.didUpdateWidget(old);
    final place = _place, lean = _lean;
    final moves = _goal != _to;
    if (reduceMotion(context)) {
      _walk.stop();
      _c.stop();
      _gesture = null;
      _to = _goal;
      return;
    }
    final onward = widget.progress > old.progress;
    if (moves) {
      _strides = onward && old.awake;
      _start = place;
      _leaned = lean;
      _to = _goal;
      _run(_walk, _strides ? 4.75 : 1.6);
    }
    if (old.awake != widget.awake) {
      // The buttons win: leave from wherever the last gesture had got to.
      final now = _gesture?.call(_c.value, _from) ?? _still(old.awake);
      if (widget.awake) {
        _play(_wake, 1.5, now);
      } else if (moves && _strides) {
        // The task is finished: arrive first, then rest.
        _play((t, from) => _sleep(t - 3.2, from), 4.5, now);
      } else {
        _play(_sleep, 1.3, now);
      }
    } else if (widget.awake &&
        !moves &&
        _gesture == null &&
        widget.step != null &&
        !identical(old.step, widget.step)) {
      _play(_nod, 1.35, _rest);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _walk.dispose();
    super.dispose();
  }

  ShellPlace? _shell() {
    if (!mounted) return null;
    final box = context.findRenderObject()! as RenderBox;
    final at = _Route(box.size, _place);
    return (
      at: box.localToGlobal(Offset(at.shell, at.y)),
      scale: SnailPathPainter.scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final arrive = Arrive.of(context);
    arrive?.shells.today = _shell;
    return GestureDetector(
      // A small answer, not an action, so screen readers skip it.
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTapUp: _touched,
      child: AnimatedBuilder(
        animation: Listenable.merge([_c, _walk, ?arrive?.clock]),
        builder: (context, _) {
          final m = _mood;
          final t = arrive?.clock.value ?? Arrive.settled;
          // It looks out once its shell is back.
          final out = Arrive.looksOut(t);
          return CustomPaint(
            size: Size.infinite,
            painter: SnailPathPainter(
              StrandColors.of(context),
              _place,
              (
                grow: m.grow * out,
                head: m.head * out,
                tilt: m.tilt + _lean,
                swell: m.swell,
              ),
              goesOn: widget.goesOn,
              since: t,
              shellAway: arrive?.shellAway ?? false,
            ),
          );
        },
      ),
    );
  }
}

/// Measures of the path for one size.
class _Route {
  _Route(Size size, SnailPlace place)
    : y = size.height - SnailPath._back,
      right = math.min(size.width, 620) - 390 {
    front = mix(_first, _last, place.front);
    shell = mix(_first, _last, place.shell);
  }

  /// The ground the snail walks on, and how much wider than 390 it is.
  final double y, right;
  late final double front, shell;

  /// The first stop leaves the whole snail on the straight.
  static const _first = 128.0;
  double get _last => 300 + right;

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
    this.since = Arrive.settled,
    this.shellAway = false,
  });

  /// Seconds since someone came to Today.
  final double since;
  final bool shellAway;
  final StrandColors c;
  final SnailPlace place;
  final SnailMood mood;
  final bool goesOn;

  static const scale = .37;
  static const _foot = 22 * scale;

  /// Where the snail is drawn, for a painter of this [size].
  Rect snail(Size size) => _Route(size, place).snail;

  /// Only the loop changes the thread ahead, and only while a step ends.
  static (Size, double, LooseThread)? _last;

  static LooseThread _ahead(Size size, _Route at, double loop) {
    if (_last case (final s, final l, final thread)
        when s == size && l == loop) {
      return thread;
    }
    final y = at.y, r = at.right, m = r / 2;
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
      Offset(threadX + 1, y + 68),
      for (final below in const [80.0, 90.0, 100.0]) Offset(threadX, y + below),
    ]);
    _last = (size, loop, thread);
    return thread;
  }

  /// As wide as the foot that left it, and thinner the older it is.
  Path _trail(_Route at) {
    final y = at.y, end = at.shell - 28;
    const corner = SnailPath._corner;
    final line = <Offset>[
      for (var d = 0.0; d < y - corner; d += 8) Offset(threadX, d),
      for (var i = 0; i < 30; i++)
        () {
          final t = i / 30, u = 1 - t;
          return Offset(threadX, y - corner) * (u * u * u) +
              Offset(threadX, y - corner / 3) * (3 * u * u * t) +
              Offset(threadX + 22, y) * (3 * u * t * t) +
              Offset(threadX + 64, y) * (t * t * t);
        }(),
      for (var x = threadX + 64; x < end; x += 8) Offset(x, y),
      Offset(end, y),
    ];
    final back = List.filled(line.length, 0.0);
    for (var i = line.length - 2; i >= 0; i--) {
      back[i] = back[i + 1] + (line[i + 1] - line[i]).distance;
    }
    final fade = math.min(230, back.first);
    final left = <Offset>[], right = <Offset>[];
    final shown = (line.length * Arrive.trail(since)).round();
    for (var i = 0; i < shown; i++) {
      final d =
          line[math.min(i + 1, line.length - 1)] - line[math.max(i - 1, 0)];
      final side = Offset(-d.dy, d.dx) / d.distance;
      final w = mix(
        _foot,
        2.5,
        Curves.easeInOut.transform((back[i] / fade).clamp(0, 1)),
      );
      left.add(line[i] + side * (w / 2));
      right.add(line[i] - side * (w / 2));
    }
    return Path()..addPolygon([...left, ...right.reversed], true);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final at = _Route(size, place);
    if (goesOn) {
      _ahead(
        size,
        at,
        place.loop,
      ).paint(canvas, c.loose, c.ground, shown: Arrive.ahead(since));
    }
    canvas.drawPath(_trail(at), Paint()..color = c.thread);
    // Its body rests on the end of the trail.
    if (Arrive.trail(since) < 1) return;
    canvas
      ..save()
      ..translate(at.front, at.y)
      // On its path the snail faces the way it goes.
      ..scale(-scale, scale)
      ..translate(-Snail.shellX, -212.5);
    Snail.paint(
      canvas,
      thread: c.thread,
      shell: shellAway ? null : c.branch,
      shellAt: Snail.shellX + (at.front - at.shell) / scale,
      grow: mood.grow,
      head: mood.head,
      tilt: mood.tilt,
      swell: mood.swell,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(SnailPathPainter o) =>
      o.c != c ||
      o.place != place ||
      o.mood != mood ||
      o.goesOn != goesOn ||
      o.since != since ||
      o.shellAway != shellAway;
}

/// The shell gives a little under the finger.
double _press(double t) => -.022 * math.sin(math.pi * span(t, 0, .5));

SnailMood _wake(double t, SnailMood from) => (
  grow: mix(from.grow, 1, ease(t, .4, 1.5)),
  head: mix(
    mix(from.head, math.max(from.head, .4), ease(t, 0, .6)),
    1,
    ease(t, .45, 1.5),
  ),
  tilt: from.tilt * (1 - ease(t, 0, .5)),
  swell: from.swell * (1 - ease(t, 0, .3)),
);

/// The head goes in after the neck, not before it.
SnailMood _sleep(double t, SnailMood from) {
  final gone = ease(t, 0, 1.3);
  return (
    grow: from.grow * (1 - gone),
    head: from.head * (1 - math.pow(gone, 3)),
    tilt: from.tilt * (1 - gone),
    swell: from.swell * (1 - gone),
  );
}

/// Asleep: looks one way, then the other, and goes back to sleep.
SnailMood _peek(double t, SnailMood _) => (
  grow: 0,
  head: .4 * (ease(t, .1, .85) - ease(t, 2.75, 3.4)),
  tilt:
      -.3 * ease(t, .75, 1.3) +
      .6 * ease(t, 1.45, 2.2) -
      .3 * ease(t, 2.35, 2.9),
  swell: _press(t),
);

/// Awake: draws into its shell, checks, and comes back out.
SnailMood _hide(double t, SnailMood _) {
  final gone = ease(t, 0, .65);
  return (
    grow: t < 1 ? 1 - gone : ease(t, 2.5, 3.6),
    head: t < 1
        ? 1 - math.pow(gone, 3).toDouble()
        : mix(.4 * ease(t, 1.15, 1.75), 1, ease(t, 2.55, 3.6)),
    tilt: -.26 * ease(t, 1.65, 2.1) + .26 * ease(t, 2.25, 2.8),
    swell: _press(t) + .03 * math.sin(math.pi * span(t, .4, 1.1)),
  );
}

/// One nod, for a finished step that does not take it any further.
SnailMood _nod(double t, SnailMood _) => (
  grow: 1,
  head: 1,
  tilt: -.27 * ease(t, .1, .6) + .27 * ease(t, .65, 1.35),
  swell: 0,
);
