import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

/// Geometry of the yThread snail on a 256 grid. Its head is a y, its shell is a
/// wound thread, and its body can stretch to any length between the two.
abstract final class Snail {
  static const width = 255.0;
  static const top = 34.0;
  static const bottom = 223.5;
  static const height = bottom - top;

  /// Where the shell rests, and how far the tail reaches past it.
  static const shellX = 160.0;
  static const tail = 84.0;

  /// Wound from the middle out. The origin is where the shell meets the body.
  static final Path _coil = () {
    const outer = 76.0, inner = 18.0, pitch = 32.0, n = 160;
    const turn = 2 * math.pi * (outer - inner) / pitch;
    final points = [
      for (var i = n; i >= 0; i--)
        Offset.fromDirection(
              math.pi / 2 - turn * i / n,
              outer - (outer - inner) * i / n,
            ) -
            const Offset(0, outer),
    ];
    return Path()..addPolygon(points, false);
  }();

  /// The line the body grows along when the snail wakes, from the tail on.
  static final PathMetric _spine =
      (Path()
            ..moveTo(244, 212.5)
            ..lineTo(100, 212.5)
            ..cubicTo(64, 212.5, 50, 196, 50, 165)
            ..lineTo(50, 104))
          .computeMetrics()
          .first;

  /// Asleep, the body ends just past the shell, at 96 on the grid. The system
  /// launch screens draw this same pose.
  static const _asleep = 148.0;

  /// Middle of the sleeping snail.
  static const asleepX = 170.0;

  static Path _body(double end) => Path()
    ..moveTo(34.5, 108)
    ..lineTo(34.5, 170)
    ..cubicTo(34.5, 204, 53.5, bottom, 88.5, bottom)
    ..lineTo(end, bottom)
    ..arcToPoint(
      Offset(end, 201.5),
      radius: const Radius.circular(11),
      clockwise: false,
    )
    ..lineTo(160, 201.5)
    ..cubicTo(134, 201.5, 116, 196.1, 98, 193.5)
    ..cubicTo(80, 190.9, 65.5, 183.5, 65.5, 164.5)
    ..lineTo(65.5, 108)
    ..close();

  /// Along the spine, how far the finished body reaches on each side.
  static final List<
    ({double at, Offset point, Offset side, double a, double b})
  >
  _reach = () {
    final body = _body(244);
    return [
      for (var at = 0.0; at < _spine.length; at += 1.5)
        () {
          final t = _spine.getTangentForOffset(at)!;
          final side = Offset(-t.vector.dy, t.vector.dx);
          double reach(int way) {
            var inside = 4.0, outside = 30.0;
            for (var i = 0; i < 10; i++) {
              final d = (inside + outside) / 2;
              final p = t.position + side * (d * way);
              body.contains(Offset(p.dx, math.max(p.dy, 108.2)))
                  ? inside = d
                  : outside = d;
            }
            return inside;
          }

          return (
            at: at,
            point: t.position,
            side: side,
            a: reach(1),
            b: reach(-1),
          );
        }(),
    ];
  }();

  /// The body grown to [length] of its spine. It narrows to a round [tip], so
  /// no frame shows a cut, and fills out as [grow] rises from the sleeping
  /// pose, which has to match the launch screens.
  static Path _grown(double length, double tip, double grow) {
    final left = <Offset>[], right = <Offset>[];
    void add(Offset p, List<Offset> to) =>
        to.add(Offset(p.dx, math.min(p.dy, bottom)));
    final full = Curves.easeInOut.transform(_span(grow, 0, .35));
    for (final r in _reach) {
      if (r.at > length) break;
      final w = full * Curves.easeInOut.transform(_span(length - r.at, 0, 70));
      add(r.point + r.side * (tip + (r.a - tip) * w), left);
      add(r.point - r.side * (tip + (r.b - tip) * w), right);
    }
    final end = _spine.getTangentForOffset(length)!;
    final side = Offset(-end.vector.dy, end.vector.dx);
    add(end.position + side * tip, left);
    add(end.position - side * tip, right);
    return Path()..addPolygon([...left, ...right.reversed], true);
  }

  static double _span(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  /// The shell alone, resting on the origin.
  static void shell(Canvas canvas, Color color) => canvas.drawPath(
    _coil,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 21
      ..color = color,
  );

  /// [grow] runs from 0, asleep in the shell, to 1. [head] is the size of the
  /// head, [shellAt] stretches the body and [tilt] turns the head, in radians.
  /// Without a [shell] only the body is drawn.
  static void paint(
    Canvas canvas, {
    required Color thread,
    required Color? shell,
    double shellAt = shellX,
    double grow = 1,
    double head = 1,
    double tilt = 0,
    double swell = 0,
  }) {
    final fill = Paint()..color = thread;
    Paint line(double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width
      ..color = thread;

    if (shell != null) {
      canvas
        ..save()
        ..translate(shellAt, 212.5)
        ..scale(1 + swell);
      Snail.shell(canvas, shell);
      canvas.restore();
    }

    var neck = const Offset(50, 108);
    if (grow >= 1) {
      canvas.drawPath(_body(shellAt + tail), fill);
    } else {
      final length = _asleep + (_spine.length - _asleep) * grow;
      final part = length / _spine.length;
      final tip = _spine.getTangentForOffset(length)!.position;
      final round = 11 + 4.5 * _span(part, .74, .9);
      canvas
        ..drawPath(_grown(length, round, grow), fill)
        ..drawLine(
          const Offset(244, 212.5),
          Offset(shellAt + tail, 212.5),
          line(22),
        )
        ..drawCircle(Offset(shellAt + tail, 212.5), 11, fill)
        ..save()
        ..clipRect(const Rect.fromLTRB(-50, -50, 350, bottom))
        ..drawCircle(tip, round, fill)
        ..restore();
      // The head rides on the end of the body as it grows.
      neck = Offset.lerp(
        Offset(tip.dx, math.min(tip.dy - 4, 223 - 16 * head)),
        neck,
        _span(part, .97, 1),
      )!;
    }
    if (head > 0) {
      canvas
        ..save()
        ..translate(neck.dx, neck.dy)
        ..rotate(tilt)
        ..scale(head)
        ..drawPath(
          Path()
            ..moveTo(-32, -56)
            ..lineTo(0, 0)
            ..lineTo(32, -56),
          line(31),
        )
        ..drawCircle(const Offset(-32, -56), 18, fill)
        ..drawCircle(const Offset(32, -56), 18, fill)
        ..restore();
    }
  }
}

/// "Thread", drawn on the same grid to ride on the back of a stretched snail.
/// With the head in front of it, the snail reads yThread.
abstract final class SnailName {
  /// Shell position and full width when the body carries the name.
  static const shellX = 838.7;
  static const width = shellX + 95;
  static const baseline = 162.0;

  static final List<Path> letters = [
    for (final (x, outline) in _outlines) _parse(outline).shift(Offset(x, 0)),
  ];

  static Path _parse(String outline) {
    final path = Path();
    for (final m in RegExp('([MLQZ])([^MLQZ]*)').allMatches(outline)) {
      final n = [
        for (final v in m[2]!.trim().split(RegExp(r'\s+')))
          if (v.isNotEmpty) double.parse(v),
      ];
      switch (m[1]) {
        case 'M':
          path.moveTo(n[0], n[1]);
        case 'L':
          path.lineTo(n[0], n[1]);
        case 'Q':
          path.quadraticBezierTo(n[0], n[1], n[2], n[3]);
        case _:
          path.close();
      }
    }
    return path;
  }

  // Outlines from Atkinson Hyperlegible Next (see its licence in assets).
  static const _outlines = [
    (
      104.30,
      'M46.1 -0.0L46.1 -108.0L2.8 -108.0L2.8 -133.6L118.5 -133.6L118.5 -108.0L75.3 -108.0L75.3 -0.0Z',
    ),
    (
      225.60,
      'M11.3 -0.0L11.3 -141.6L39.2 -141.6L39.2 -85.7Q41.5 -89.7 45.8 -93.3Q50.1 -96.9 56.2 -99.3Q62.3 -101.8 70.0 -101.8Q82.7 -101.8 90.0 -97.0Q97.2 -92.2 100.3 -83.0Q103.3 -73.9 103.3 -60.9L103.3 -0.0L75.5 -0.0L75.5 -53.7Q75.5 -60.9 74.5 -66.8Q73.6 -72.7 70.2 -76.3Q66.8 -79.9 59.0 -79.9Q48.9 -79.9 44.1 -72.7Q39.2 -65.6 39.2 -51.5L39.2 -0.0Z',
    ),
    (
      339.80,
      'M11.3 -0.0L11.3 -99.2L33.1 -99.2L38.5 -81.0Q41.8 -88.6 46.4 -93.2Q51.0 -97.9 57.2 -100.0Q63.4 -102.1 71.1 -101.8L71.1 -73.8Q60.3 -75.0 53.2 -72.6Q46.1 -70.3 42.6 -64.3Q39.2 -58.4 39.2 -48.6L39.2 -0.0Z',
    ),
    (
      415.00,
      'M59.2 2.4Q43.3 2.4 31.3 -4.0Q19.2 -10.4 12.6 -22.2Q5.9 -34.0 5.9 -50.1Q5.9 -65.9 13.0 -77.4Q20.2 -89.0 32.0 -95.4Q43.9 -101.8 58.2 -101.8Q70.3 -101.8 79.9 -97.3Q89.6 -92.9 96.2 -84.8Q102.9 -76.7 106.0 -65.8Q109.1 -55.0 108.1 -42.2L33.4 -42.2Q34.5 -36.0 37.0 -31.7Q39.5 -27.4 43.0 -24.7Q46.4 -22.0 50.5 -20.8Q54.5 -19.6 58.6 -19.6Q65.8 -19.6 71.0 -21.8Q76.2 -24.0 79.2 -27.4L101.9 -19.4Q94.5 -8.5 83.1 -3.0Q71.8 2.4 59.2 2.4ZM33.3 -59.7L81.9 -59.7Q81.5 -66.2 78.4 -70.9Q75.3 -75.6 70.3 -78.2Q65.3 -80.7 58.8 -80.7Q53.0 -80.7 47.7 -78.7Q42.3 -76.7 38.6 -72.1Q34.9 -67.5 33.3 -59.7Z',
    ),
    (
      527.60,
      'M39.2 2.4Q29.8 2.4 22.0 -1.1Q14.1 -4.7 9.5 -11.2Q4.9 -17.6 4.9 -26.6Q4.9 -38.4 13.2 -45.6Q21.5 -52.8 36.6 -56.7Q51.7 -60.7 72.0 -62.2L72.0 -65.1Q72.0 -73.9 67.2 -78.2Q62.4 -82.5 53.4 -82.5Q46.6 -82.5 41.7 -79.4Q36.8 -76.3 35.2 -70.0L11.4 -78.4Q16.0 -88.7 27.3 -95.2Q38.6 -101.8 54.6 -101.8Q76.0 -101.8 87.3 -92.3Q98.5 -82.8 98.5 -60.6L98.5 -38.5Q98.5 -31.8 98.9 -24.5Q99.4 -17.3 100.2 -10.9Q101.0 -4.5 102.0 -0.0L76.2 -0.0L72.5 -12.3Q67.2 -4.6 58.7 -1.1Q50.2 2.4 39.2 2.4ZM49.2 -17.0Q55.7 -17.0 60.9 -19.2Q66.0 -21.3 69.0 -26.5Q72.0 -31.7 72.0 -40.8L72.0 -45.0Q53.9 -43.7 43.9 -40.1Q33.9 -36.4 33.9 -28.5Q33.9 -23.3 38.1 -20.2Q42.4 -17.0 49.2 -17.0Z',
    ),
    (
      638.00,
      'M49.5 2.4Q37.0 2.4 27.1 -3.9Q17.2 -10.3 11.6 -22.1Q5.9 -33.9 5.9 -50.2Q5.9 -66.4 11.6 -77.9Q17.2 -89.4 27.1 -95.6Q37.0 -101.8 49.5 -101.8Q58.4 -101.8 66.8 -97.6Q75.3 -93.4 80.1 -85.2L80.1 -141.6L107.9 -141.6L107.9 -38.5Q107.9 -31.6 108.6 -21.5Q109.2 -11.4 111.3 -0.0L84.8 -0.0L80.9 -13.1Q74.6 -5.1 66.4 -1.3Q58.2 2.4 49.5 2.4ZM58.3 -19.5Q64.8 -19.5 69.9 -22.7Q75.1 -25.8 78.2 -32.5Q81.3 -39.2 81.3 -49.7Q81.3 -65.4 74.5 -72.6Q67.8 -79.9 58.3 -79.9Q48.6 -79.9 41.8 -72.2Q35.1 -64.6 35.1 -50.2Q35.1 -35.7 41.8 -27.6Q48.6 -19.5 58.3 -19.5Z',
    ),
  ];
}
