import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import 'strand_arrive.dart';
import 'strand_live_snail.dart';
import 'strand_opening.dart';
import 'strand_style.dart';

/// Done is taut, now is thick and what is still ahead hangs loose.
enum Strand { none, done, now, ahead }

enum Knot {
  none,

  /// A loop pulled tight.
  done,

  /// A loop still open. Every task has its own.
  ahead,
  time,

  /// A thought, on a loose end of its own.
  branch,

  /// The snail, on the task in progress.
  snail,

  /// Thread wound up out of the way, and the same place once it is unwound.
  ball,
  unwound,
}

/// One smooth, loose thread. The curve is a cubic B-spline over its guides, so
/// it has no corners, and it is drawn like a pen stroke: fuller on the way down
/// and thin around the turns. Where it crosses itself, one side passes over.
class LooseThread {
  factory LooseThread(List<Offset> guides) {
    final at = <Offset>[];
    for (var i = 0; i + 3 < guides.length; i++) {
      for (var j = 0; j < _steps; j++) {
        final t = j / _steps, u = 1 - t;
        at.add(
          guides[i] * (u * u * u / 6) +
              guides[i + 1] * ((3 * t * t * t - 6 * t * t + 4) / 6) +
              guides[i + 2] * ((-3 * t * t * t + 3 * t * t + 3 * t + 1) / 6) +
              guides[i + 3] * (t * t * t / 6),
        );
      }
    }
    // The curve touches a guide that has its neighbours evenly on both sides.
    at.add(guides[guides.length - 2]);

    final along = [
      for (var i = 0; i < at.length; i++)
        _unit(at[math.min(i + 1, at.length - 1)] - at[math.max(i - 1, 0)]),
    ];
    var width = [
      for (final d in along)
        mix(_thin, _thick, math.pow(math.max(0, d.dy), 1.6).toDouble()),
    ];
    for (var pass = 0; pass < 5; pass++) {
      width = [
        for (var i = 0; i < width.length; i++)
          (width[math.max(i - 1, 0)] +
                  2 * width[i] +
                  width[math.min(i + 1, width.length - 1)]) /
              4,
      ];
    }

    Path ribbon(int from, int to) => Path()
      ..addPolygon([
        for (var i = from; i <= to; i++)
          at[i] + Offset(-along[i].dy, along[i].dx) * (width[i] / 2),
        for (var i = to; i >= from; i--)
          at[i] - Offset(-along[i].dy, along[i].dx) * (width[i] / 2),
      ], true);

    final over = <({int end, Path gap, double width, Path thread})>[];
    for (var i = 0; i + 1 < at.length; i++) {
      for (var j = i + 6; j < math.min(at.length - 1, i + 80); j++) {
        if (!_cross(at[i], at[i + 1], at[j], at[j + 1])) continue;
        int reach(int step) {
          var n = j;
          var length = 0.0;
          while (n > 1 && n < at.length - 2 && length < 3.4) {
            length += (at[n + step] - at[n]).distance;
            n += step;
          }
          return n;
        }

        final a = reach(-1), b = reach(1);
        over.add((
          end: b,
          gap: Path()..addPolygon(at.sublist(a, b + 1), false),
          width: width[j] + 2.6,
          thread: ribbon(a - 1, b + 1),
        ));
      }
    }
    return LooseThread._(ribbon, at, over);
  }

  LooseThread._(this._ribbon, this._at, this._over);

  static const _steps = 12;
  static const _thin = 1.5, _thick = 2.7;

  final Path Function(int from, int to) _ribbon;
  final List<Offset> _at;
  final List<({int end, Path gap, double width, Path thread})> _over;

  static Offset _unit(Offset o) =>
      o.distance == 0 ? const Offset(0, 1) : o / o.distance;

  static bool _cross(Offset a, Offset b, Offset c, Offset d) {
    double side(Offset p, Offset q, Offset r) =>
        (q.dx - p.dx) * (r.dy - p.dy) - (q.dy - p.dy) * (r.dx - p.dx);
    return side(a, b, c) * side(a, b, d) < 0 &&
        side(c, d, a) * side(c, d, b) < 0;
  }

  int _until(double shown) => ((_at.length - 1) * shown).round();

  /// Where it ends when only [shown] of it is out.
  Offset tip(double shown) => _at[_until(shown)];

  /// Draws as much of it as is [shown], from the start.
  void paint(Canvas canvas, Color thread, Color ground, {double shown = 1}) {
    final end = _until(shown);
    final fill = Paint()..color = thread;
    canvas.drawPath(_ribbon(0, end), fill);
    for (final o in _over) {
      if (o.end > end) break;
      canvas
        ..drawPath(
          o.gap,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = o.width
            ..color = ground,
        )
        ..drawPath(o.thread, fill);
    }
  }
}

/// The shape a loose thread takes, decided by [seed]. The same task always
/// gets the same one: a loop that changed would look alive.
class _Hang {
  _Hang(String seed) {
    var h = 7;
    for (final unit in seed.codeUnits) {
      h = (h * 31 + unit) & 0x3fffffff;
    }
    double pick(int bits, double a, double b) =>
        mix(a, b, ((h >> bits) % 17) / 16);
    side = (h >> 4).isEven ? 1 : -1;
    width = pick(2, 13, 18.5);
    height = pick(7, 8.5, 11);
    lean = pick(11, -12, 16) * math.pi / 180;
  }

  late final double side, width, height, lean;

  /// How far to the side the thread hangs around its loop, or is pulled by a
  /// loose end.
  static double _rest(String? seed) {
    if (seed == null) return 0;
    if (LooseEnd._of(seed) case final end?) return end._rest;
    final hang = _Hang(seed);
    return -hang.side * hang.width * .72;
  }

  static const straight = (x: 0.0, slope: 0.0);

  /// Where the threads of two rows meet: halfway between them, on a slant.
  static _Joint join(String? before, String? after) {
    final a = _rest(before), b = _rest(after);
    return (x: (a + b) / 2, slope: (b - a) / 32);
  }

  /// Guides from [top] to [bottom]. [open] is the size of the loop at [loopY];
  /// at 0 it is pulled tight, onto the line of the thread. [pull] is how far
  /// the thread is from its place at [through].
  List<Offset> guides(
    double top,
    double bottom, {
    required _Joint enter,
    required _Joint leave,
    double? through,
    double pull = 0,
    double? loopY,
    double open = 1,
  }) {
    Offset on(double dx, double y) => Offset(threadX + dx, y);
    List<Offset> end(_Joint at, double y) => [
      for (final d in const [-4.0, 0.0, 4.0]) on(at.x + at.slope * d, y + d),
    ];
    final out = end(enter, top);

    void sway(double from, double to) {
      final gap = to - from;
      if (gap < 110) return;
      // Goes on the way it came in, or there would be a corner.
      final way = from == top && enter.slope != 0 ? enter.slope.sign : -side;
      final by = math.min(9.0, gap * .06) * way;
      out
        ..add(on(by, from + gap * .34))
        ..add(on(-by, from + gap * .68));
    }

    var last = top;
    if (loopY != null && open > .02) {
      final w = width * open, h = height * open;
      // The turns outside the loop need room; in a tight row the place where
      // it meets the next one does their work.
      bool fits(double y) =>
          loopY + h * y > top + 14 && loopY + h * y < bottom - 14;
      for (final (x, y) in const [
        (-.3, -2.0),
        (-.12, -.85),
        (.72, 1.12),
        (1.5, .55),
        (1.5, -.55),
        (.72, -1.12),
        (-.12, .85),
        (-.3, 2.0),
      ]) {
        if (y.abs() == 2 && !fits(y)) continue;
        final dx = side * w * (x - .42), dy = h * y;
        out.add(
          on(
            pull * (1 - open) + dx * math.cos(lean) - dy * math.sin(lean) * .6,
            loopY + dx * math.sin(lean) + dy * math.cos(lean),
          ),
        );
      }
      last = loopY + h * 2;
    } else if (loopY ?? through case final y?) {
      out.add(on(pull, y));
      last = y;
    }
    sway(last, bottom);
    return out..addAll(end(leave, bottom));
  }
}

typedef _Joint = ({double x, double slope});

/// The end of thread a thought hangs from. The shapes take turns, so that two
/// in a row never look alike. None has a loop: that is a task.
class LooseEnd {
  const LooseEnd._(this._turn);

  static LooseEnd? _of(String seed) => seed.startsWith('~')
      ? LooseEnd._(int.parse(seed.substring(1)) % _shapes.length)
      : null;

  /// Stands for the thought that came in at [turn] in [OnThread.before] and
  /// [OnThread.after].
  static String seed(int turn) => '~$turn';

  final int _turn;

  /// How far to the side it pulls the thread.
  double get _rest => const [-4.0, 3.0, -2.0, 5.0, -5.0][_turn];

  static const _tip = Offset(19, 0);

  /// Leaves the thread about where the row begins and goes its own way.
  List<Offset> _guides(_Joint from) => [
    for (final d in const [-4.0, 0.0, 4.0])
      Offset(from.x + from.slope * d, d - 25),
    ..._shapes[_turn],
    _tip,
    _tip * 2 - _shapes[_turn].last,
  ];

  static const _shapes = [
    // Hangs low and comes back up.
    [Offset(-3, -10), Offset(-1, 3), Offset(6, 11), Offset(14, 8)],
    // A wave.
    [
      Offset(8, -16),
      Offset(13, -8),
      Offset(7, -1),
      Offset(6, 7),
      Offset(14, 8),
    ],
    // Goes around the thread first.
    [
      Offset(-6, -15),
      Offset(-12, -6),
      Offset(-9, 5),
      Offset(1, 6),
      Offset(10, 1),
    ],
    // Reaches out and drops.
    [Offset(1, -17), Offset(7, -15), Offset(16, -16), Offset(20, -8)],
    // Crosses the thread and comes back under it.
    [
      Offset(7, -15),
      Offset(7, -6),
      Offset(-6, -2),
      Offset(-9, 7),
      Offset(3, 10),
      Offset(13, 7),
    ],
  ];
}

/// Paints one row's worth of thread behind [child]. Rows are stacked without
/// gaps so the segments join into a single line.
class OnThread extends StatelessWidget {
  const OnThread({
    super.key,
    required this.child,
    this.above = Strand.done,
    this.below = Strand.done,
    this.knot = Knot.none,
    this.knotY = 0,
    this.from = 0,
    this.seed = '',
    this.turn,
    this.before,
    this.after,
    this.onSheet = false,
    this.lag = 0,
    this.padding = const EdgeInsets.fromLTRB(hang, 0, edge, 0),
  });

  final Widget child;
  final Strand above, below;
  final Knot knot;
  final double knotY;

  /// Where the thread begins, for rows that sit under the status bar.
  final double from;

  /// Gives a loose thread its shape.
  final String seed;

  /// Gives a thought its loose end. Once sorted, the row keeps it so that the
  /// thread stays where it was.
  final int? turn;

  /// The [seed] of the rows next to it when they carry a loop or a loose end,
  /// so that the thread runs through all of them as one curve.
  final String? before, after;
  final bool onSheet;

  /// Seconds the thread takes to get here beyond the straight way down.
  final double lag;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final arrive = Arrive.of(context);
    final height = MediaQuery.sizeOf(context).height;
    if (knot == Knot.snail) {
      arrive?.shells.agenda = () {
        // The list may have dropped the row, or another task may be current.
        if (!context.mounted) return null;
        final row = context.widget as OnThread;
        if (row.knot != Knot.snail) return null;
        final box = context.findRenderObject()! as RenderBox;
        return (
          at: box.localToGlobal(Offset(threadX, row.knotY)),
          scale: _RowPainter.shell,
        );
      };
    }
    // A thought is sorted from a sheet: its end moves once that is gone.
    final wait = turn != null && knot != Knot.branch
        ? Motion.sheetOut
        : Duration.zero;
    return TweenAnimationBuilder(
      // Loops tighten into knots, the ball unwinds and a loose end is drawn in,
      // instead of switching.
      tween: Tween<Offset>(
        end: Offset(
          knot == Knot.done || knot == Knot.ball ? 1 : 0,
          knot == Knot.branch ? 1 : 0,
        ),
      ),
      duration: motion(context, wait + Motion.resize),
      curve: Interval(
        wait.inMilliseconds / (wait + Motion.resize).inMilliseconds,
        1,
        curve: Motion.calm,
      ),
      builder: (context, form, child) => CustomPaint(
        painter: _RowPainter(
          StrandColors.of(context),
          this,
          form.dx,
          form.dy,
          arrive,
          height,
          () => (context.findRenderObject()! as RenderBox)
              .localToGlobal(Offset.zero)
              .dy,
        ),
        child: child,
      ),
      child: Padding(
        padding: padding,
        child: arrive == null
            ? child
            : FadeTransition(
                opacity: arrive.clock.drive(
                  Animatable.fromCallback(Arrive.words),
                ),
                child: child,
              ),
      ),
    );
  }
}

class _RowPainter extends CustomPainter {
  _RowPainter(
    this.c,
    this.row,
    this.tied,
    this.out,
    this.arrive,
    this.height,
    this.top,
  ) : super(repaint: arrive?.clock);
  final Arrive? arrive;

  /// Of the screen, and where on it the row begins.
  final double height;
  final ValueGetter<double> top;

  /// How far the knot has formed.
  double _set = 1;
  final StrandColors c;
  final OnThread row;
  final double tied;

  /// How much of the loose end is out.
  final double out;

  static const thin = 2.5;
  static const thick = 8.0;
  static const shell = .15;

  Color get _ground => row.onSheet ? c.raised : c.ground;

  @override
  void paint(Canvas canvas, Size size) {
    final t = arrive?.clock.value ?? Arrive.settled;
    if (t == Arrive.settled) {
      _set = 1;
      return _paint(canvas, size);
    }
    final y = top(), front = Arrive.front(t - row.lag, height);
    if (front <= y) return;
    _set = Arrive.knot(t - row.lag, y + row.knotY, height);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, size.width, front - y));
    _paint(canvas, size);
    canvas.restore();
  }

  void _paint(Canvas canvas, Size size) {
    final OnThread(:above, :below, :knot, :knotY, :from) = row;
    final loops = knot == Knot.ahead || knot == Knot.done;
    if (from > 0) {
      canvas.drawCircle(
        Offset(threadX, from),
        thin / 2,
        Paint()..color = c.thread,
      );
    }
    if (knot == Knot.ahead ||
        (above == Strand.ahead && below == Strand.ahead)) {
      _loose(canvas, size, 0, size.height, loopY: loops ? knotY : null);
    } else {
      final split = knot == Knot.none ? from : knotY;
      if (split > from) _segment(canvas, size, above, from, split);
      _segment(canvas, size, below, split, size.height);
    }

    final at = Offset(threadX, knotY);
    switch (knot) {
      case Knot.none:
        break;
      case Knot.done || Knot.ahead:
        _tie(canvas, at);
      case Knot.ball || Knot.unwound:
        _ball(canvas, at);
      case Knot.snail:
        canvas
          ..save()
          // Its foot covers the thread.
          ..translate(at.dx - thin / 2, at.dy)
          ..rotate(math.pi / 2)
          ..scale(-shell, shell)
          ..translate(-LiveSnail.shellX, -LiveSnail.ground);
        LiveSnail.paint(
          canvas,
          thread: c.thread,
          shell: (arrive?.shellAway ?? false) ? null : c.branch,
          mood: (out: 0, low: 0, horns: 0, look: 0, swell: 0, roll: 0),
        );
        canvas.restore();
      case Knot.time:
        final hands = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = c.ink;
        canvas
          ..save()
          ..translate(at.dx, at.dy)
          ..scale(_set)
          ..translate(-at.dx, -at.dy)
          ..drawCircle(at, 10, Paint()..color = _ground)
          ..drawCircle(at, 9, hands)
          ..drawPath(
            Path()
              ..moveTo(at.dx, at.dy - 4.5)
              ..lineTo(at.dx, at.dy)
              ..lineTo(at.dx + 3, at.dy + 2),
            hands,
          )
          ..restore();
      case Knot.branch:
        break;
    }
    _end(canvas, at);
  }

  void _end(Canvas canvas, Offset at) {
    final shown = out * _set, turn = row.turn;
    if (shown == 0 || turn == null) return;
    final seed = LooseEnd.seed(turn);
    final from = _Hang.join(row.before, seed);
    final thread = LooseThread([
      for (final o in LooseEnd._of(seed)!._guides(from)) at + o,
    ])..paint(canvas, c.branch, _ground, shown: shown);
    canvas.drawCircle(
      thread.tip(shown),
      4.5 * span(shown, 0, .6),
      Paint()..color = c.branch,
    );
  }

  void _loose(Canvas canvas, Size size, double y0, double y1, {double? loopY}) {
    if (y1 - y0 < 1) return;
    final OnThread(:above, :below, :knot, :seed, :before, :after) = row;
    // Tied or not, a task keeps its place in the curve.
    final own = row.turn != null
        ? LooseEnd.seed(row.turn!)
        : knot == Knot.ahead || knot == Knot.done
        ? seed
        : null;
    LooseThread(
      _Hang(seed).guides(
        y0,
        y1,
        enter: y0 > 0 || above != Strand.ahead
            ? _Hang.straight
            : _Hang.join(before, own),
        leave: y1 < size.height || below != Strand.ahead
            ? _Hang.straight
            : _Hang.join(own, after),
        through: knot == Knot.time || row.turn != null ? row.knotY : null,
        pull: row.turn == null ? 0 : _Hang._rest(own) * 1.2,
        loopY: loopY,
        open: (1 - tied) * (1 - out) * _set,
      ),
    ).paint(canvas, c.loose, _ground);
  }

  /// A few turns of thread around itself.
  void _tie(Canvas canvas, Offset at) {
    if (tied == 0) return;
    final turn = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = _ground;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(-.42)
      ..scale(tied * _set)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 13, height: 10.8),
          const Radius.circular(5.2),
        ),
        Paint()..color = c.thread,
      );
    for (final x in const [-2.2, 2.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, -5.6)
          ..quadraticBezierTo(x + 3, 0, x, 5.6),
        turn,
      );
    }
    canvas.restore();
  }

  void _ball(Canvas canvas, Offset at) {
    if (tied == 0) return;
    const r = 12.5;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(-4 * (1 - tied * _set))
      ..scale(tied * _set)
      ..drawCircle(Offset.zero, r, Paint()..color = _ground);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..color = c.loose;
    final wraps = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: r))
      ..moveTo(.1 * r, -.97 * r)
      ..quadraticBezierTo(.72 * r, -.42 * r, .72 * r, .66 * r)
      ..moveTo(.52 * r, -.84 * r)
      ..quadraticBezierTo(.98 * r, -.3 * r, .98 * r, .12 * r);
    for (final (x, y) in const [(0.0, -.41), (0.0, -.04), (.16, .34)]) {
      wraps
        ..moveTo((x - .93) * r, (y - .12) * r)
        ..quadraticBezierTo(
          .05 * r,
          (y - .42) * r,
          (.66 - 2.1 * x) * r,
          (y * .83 + .42) * r,
        );
    }
    canvas
      ..drawPath(wraps, line)
      ..restore();
  }

  void _segment(Canvas canvas, Size size, Strand s, double y0, double y1) {
    switch (s) {
      case Strand.none:
        return;
      case Strand.done:
        canvas.drawRect(
          Rect.fromLTRB(threadX - thin / 2, y0, threadX + thin / 2, y1),
          Paint()..color = c.thread,
        );
      case Strand.ahead:
        _loose(canvas, size, y0, y1);
      case Strand.now:
        final taper = math.min(40.0, (y1 - y0) / 3);
        const a = thin / 2, b = thick / 2;
        canvas.drawPath(
          Path()
            ..moveTo(threadX - a, y0)
            ..cubicTo(
              threadX - a,
              y0 + taper / 2,
              threadX - b,
              y0 + taper / 2,
              threadX - b,
              y0 + taper,
            )
            ..lineTo(threadX - b, y1 - taper)
            ..cubicTo(
              threadX - b,
              y1 - taper / 2,
              threadX - a,
              y1 - taper / 2,
              threadX - a,
              y1,
            )
            ..lineTo(threadX + a, y1)
            ..cubicTo(
              threadX + a,
              y1 - taper / 2,
              threadX + b,
              y1 - taper / 2,
              threadX + b,
              y1 - taper,
            )
            ..lineTo(threadX + b, y0 + taper)
            ..cubicTo(
              threadX + b,
              y0 + taper / 2,
              threadX + a,
              y0 + taper / 2,
              threadX + a,
              y0,
            )
            ..close(),
          Paint()..color = c.thread,
        );
    }
  }

  @override
  bool shouldRepaint(_RowPainter o) =>
      o.c != c ||
      o.arrive != arrive ||
      o.height != height ||
      o.row.lag != row.lag ||
      o.tied != tied ||
      o.out != out ||
      o.row.above != row.above ||
      o.row.below != row.below ||
      o.row.knot != row.knot ||
      o.row.knotY != row.knotY ||
      o.row.from != row.from ||
      o.row.seed != row.seed ||
      o.row.turn != row.turn ||
      o.row.before != row.before ||
      o.row.after != row.after ||
      o.row.onSheet != row.onSheet;
}
