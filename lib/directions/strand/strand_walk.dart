import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'strand_live_snail.dart';
import 'strand_opening.dart';
import 'strand_snail_path.dart';
import 'strand_style.dart';
import 'strand_thread.dart';

/// How the snail was when it set off for another task, and where.
typedef SnailLeft = ({
  /// Its path, measured from the top of the next task.
  Rect path,
  SnailPlace place,
  SnailMood mood,

  /// Whether the thread already went on.
  bool goesOn,

  /// Where it met what came after.
  ThreadJoint into,
});

/// The snail goes from one task to the next along the thread they share:
/// around the turn, back under the ground, down the side and around the corner.
class StrandWalk extends CustomPainter {
  StrandWalk(
    this.c, {
    required this.clock,
    required this.from,
    required this.to,
    required this.place,
    required this.into,
  }) : super(repaint: clock);

  final StrandColors c;

  /// Seconds since it set off.
  final Animation<double> clock;
  final SnailLeft from;

  /// Its path in the next task. That one can still change under way.
  final ValueGetter<Rect> to;
  final SnailPlace place;
  final ThreadJoint into;

  static const seconds = 7.0;

  /// The next task takes the place of its row.
  static double shown(double t) => span(t, .05, .28);

  /// How far the page has moved to it.
  static double page(double t) => ease(t, .5, 3.3);

  /// The thread runs behind the header while the page moves.
  static double veil(double t) => ease(t, .5, .9) - ease(t, 2.9, 3.3);

  // Drawn once for each size.
  Rect? _drawn;
  late SnailRoute _here, _there;
  late LooseThread _ahead, _beyond;
  late List<Offset> _line, _wait;
  late List<double> _far;
  late double _start, _end, _turn, _side, _low;

  void _draw(Rect to) {
    if (_drawn == to) return;
    _drawn = to;
    _here = SnailRoute(from.path.size, from.place);
    _there = SnailRoute(to.size, place);
    // The loop is pulled straight before the snail gets to it.
    _ahead = _here.ahead(0);
    _beyond = _there.ahead(place.loop, into);
    final ground = to.top + _there.y;
    final level = from.path.top + _here.y;
    // It stands on level ground, and the loose thread rises a little.
    Offset joined(Offset p) => Offset(
      p.dx,
      mix(
        level,
        p.dy,
        span(p.dx, math.min(_here.front + 60, _bend - 20), _bend),
      ),
    );
    _line = [
      Offset(SnailRoute.level, level),
      for (var i = 0; i <= 600; i++)
        if (_ahead.tip(i / 600) + from.path.topLeft case final p
            when p.dy < 0 && (i > 300 || p.dx > SnailRoute.level + 2))
          p.dy < level + 4 ? joined(p) : p,
      for (var y = 0.0; y < to.top; y += 8) Offset(threadX, y),
      for (final p in _there.down) p + to.topLeft,
      // Past where it stops, or its head would have no line to follow.
      for (var x = SnailRoute.level; x < _there.front + 160; x += 4)
        Offset(x, ground),
    ];
    _far = [0];
    for (var i = 1; i < _line.length; i++) {
      _far.add(_far.last + (_line[i] - _line[i - 1]).distance);
    }
    double where(bool Function(Offset) there) =>
        _far[math.max(0, _line.indexWhere(there))];
    final set = _line.indexWhere((p) => p.dx >= _here.front);
    _start = _far[set] - (_line[set].dx - _here.front);
    _turn = where((p) => p.dx >= 300 + _here.right);
    _side = where((p) => p.dy > level + 40);
    _low = where((p) => p.dy > ground - 84);
    _end = _far.last - (_line.last.dx - _there.front);
    final loose = _beyond.tip(0).dx + 4;
    _wait = [
      for (final p in _line)
        if (p.dy >= -4 && (p.dy < ground - 1 || p.dx < loose)) p,
    ];
  }

  /// Where the ground ends and the turn begins.
  double get _bend => 340 + _here.right;

  Offset _at(double far) {
    if (far <= 0) return _line.first + Offset(far, 0);
    var low = 0, high = _far.length - 1;
    while (high - low > 1) {
      final middle = (low + high) ~/ 2;
      _far[middle] <= far ? low = middle : high = middle;
    }
    return Offset.lerp(
      _line[low],
      _line[high],
      span(far, _far[low], _far[high]),
    )!;
  }

  double _front(double t) => mix(
    _start,
    _end,
    const Cubic(.42, .02, .38, 1).transform(span(t, .35, 5.6)),
  );

  /// The front of its body, from the top of the next task.
  Offset get front {
    _draw(to());
    return _at(_front(clock.value));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final to = this.to(), t = clock.value;
    _draw(to);
    final come = shown(t);
    final front = _front(t);

    void loose(LooseThread thread, Offset at, double shown, [double? passed]) {
      if (shown == 0) return;
      canvas
        ..save()
        ..translate(at.dx, at.dy);
      if (passed != null) _here.passed(canvas, passed);
      thread.paint(canvas, c.loose.withValues(alpha: shown), c.ground);
      canvas.restore();
    }

    final loop = from.place.loop * (1 - ease(t, 0, .7));
    // Its end lets go of the row that leaves, to go on straight.
    final held = 1 - ease(t, 0, .4);
    loose(
      loop > 0 || held > 0
          ? _here.ahead(loop, (
              x: from.into.x * held,
              slope: from.into.slope * held,
            ))
          : _ahead,
      from.path.topLeft,
      from.goesOn ? 1 : come,
      front < _side ? math.min(_at(front).dx, _bend) : _bend,
    );
    loose(_beyond, to.topLeft, come);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(
        Path()..addPolygon(_wait, false),
        line
          ..strokeWidth = 2.4
          ..color = c.loose.withValues(alpha: come),
      )
      ..drawPath(
        Path()..addPolygon([
          for (final p in _here.down) p + from.path.topLeft,
          for (final (i, p) in _line.indexed)
            if (_far[i] < front + 16) p,
          _at(front + 16),
        ], false),
        line
          ..strokeWidth = SnailPathPainter.thread
          ..color = c.thread,
      );

    // Smaller where it passes between the edge and the words.
    final small =
        1 -
        .53 * ease(front, _turn - 6, _turn + 80) +
        .53 * ease(front, _low - 30, _low + 130);
    final scale = SnailPathPainter.scale * small;
    final m = from.mood;
    final behind =
        front -
        _front(t - .07) +
        (_here.front - _here.shell) * (1 - ease(t, 0, 1));
    LiveSnail.paint(
      canvas,
      thread: c.thread,
      shell: c.branch,
      scale: scale,
      shellAt: LiveSnail.shellX + behind / scale,
      along: (p) {
        final far = front + (LiveSnail.shellX - p.dx) * scale;
        final way = _at(far + 9) - _at(far - 9);
        final up = Offset(way.dy, -way.dx) / math.max(.001, way.distance);
        return _at(far) +
            up *
                ((LiveSnail.ground - p.dy) * scale -
                    SnailPathPainter.thread / 2);
      },
      mood: (
        out: mix(
          mix(m.out, math.max(m.out, .42), ease(t, .1, .7)),
          1,
          ease(t, .5, 1.5),
        ),
        low: mix(m.low, .85, ease(t, .1, .9)) * (1 - ease(t, 4.7, 5.9)),
        // Drawn in for the turn, which is close to the edge.
        horns: mix(
          m.horns * (1 - ease(front, _turn - 60, _turn)),
          1,
          ease(front, _side - 60, _side + 150),
        ),
        look:
            m.look * (1 - ease(t, 0, .5)) -
            .2 * (ease(t, 5.7, 6.2) - ease(t, 6.25, seconds)),
        swell: m.swell * (1 - ease(t, 0, .3)),
        roll:
            m.roll * (1 - ease(t, 0, .5)) +
            .07 * (ease(t, .5, 1.2) - ease(t, 1.2, 2.2)) -
            .06 * (ease(t, 4.9, 5.5) - ease(t, 5.5, 6.3)),
      ),
    );
  }

  @override
  bool shouldRepaint(StrandWalk o) =>
      o.c != c || o.from != from || o.place != place || o.into != into;
}

/// Lets what passes under the header fade instead of being cut off.
class StrandVeil extends StatelessWidget {
  const StrandVeil(this.opacity, {super.key});
  final Animation<double> opacity;

  @override
  Widget build(BuildContext context) {
    final ground = StrandColors.of(context).ground;
    return IgnorePointer(
      child: FadeTransition(
        opacity: opacity,
        child: SizedBox(
          width: double.infinity,
          height: 26,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [ground, ground.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
