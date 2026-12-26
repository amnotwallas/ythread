import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'strand_opening.dart';
import 'strand_snail.dart';

/// How far the snail is [out] of its shell, how [low] it carries its head, how
/// long its [horns] are and where it looks. The shell can [swell] and [roll].
typedef SnailMood = ({
  double out,
  double low,
  double horns,
  double look,
  double swell,
  double roll,
});

/// The snail that lives in the app. It has the shell of the logo and a body
/// of its own, on the same 256 grid and facing left like it.
abstract final class LiveSnail {
  static const ground = 224.5;
  static const shellX = Snail.shellX;

  /// How high over the ground the shell rests on its back.
  static const back = 25.0;

  // One outline in three poses: the tip of the tail, the back, under the
  // shell, the neck, the top of the head, its front, the chest and the foot.
  static const _asleep = <double>[
    302.0, 224.5, //
    276, 222, 254, 196, 214, 192,
    186, 189, 159, 190, 134, 192,
    120, 193, 107, 196, 97, 201,
    90, 204, 85, 208, 81, 212,
    78, 215, 76, 217, 75.5, 219,
    75, 221, 75, 222, 76, 223,
    77, 224, 79, 224.5, 86, 224.5,
  ];
  static const _reaching = <double>[
    302.0, 224.5, //
    276, 222, 256, 199, 222, 193,
    190, 188, 154, 196, 126, 190,
    102, 184, 84, 171, 69, 161,
    59, 154, 47, 150, 34, 152,
    12, 155, 0, 169, 3, 186,
    5, 199, 10, 207, 19, 213,
    31, 221, 50, 224.5, 86, 224.5,
  ];
  static const _upright = <double>[
    302.0, 224.5, //
    276, 222, 258, 200, 226, 193,
    190, 187, 154, 196, 128, 187,
    102, 178, 90, 158, 80, 134,
    73, 117, 60, 106, 43, 106,
    22, 106, 9, 121, 11, 140,
    13, 158, 19, 168, 24, 184,
    31, 208, 48, 224.5, 86, 224.5,
  ];

  /// How much of a turn of the head each point follows.
  static const _turns = <double>[
    0.0, //
    0, 0, 0,
    0, 0, 0,
    .1, .4, .75,
    .95, 1, 1,
    1, 1, .95,
    .75, .5, .3,
    .1, 0, 0,
  ];

  /// With [along] it bends: every point of the grid is taken to its place on
  /// the line it follows, at [scale].
  static void paint(
    Canvas canvas, {
    required Color thread,
    required Color shell,
    required SnailMood mood,
    double shellAt = shellX,
    Offset Function(Offset)? along,
    double scale = 1,
  }) {
    final (:out, :low, :horns, :look, :swell, :roll) = mood;
    final behind = shellAt - shellX;

    // It comes out along the ground first and lifts its head after.
    double at(int i) {
      final a = _asleep[i], b = _reaching[i];
      final c = mix(_upright[i], b, low);
      final u = 1 - out;
      final over = 2 * b - (a + c) / 2;
      return u * u * a + 2 * u * out * over + out * out * c;
    }

    final pivot = Offset(mix(100, 62, out), mix(206, 176, out * (1 - low)));
    Offset point(int i) {
      var p = Offset(at(i * 2), at(i * 2 + 1));
      final turn = look * _turns[i];
      if (turn != 0) {
        final d = p - pivot, c = math.cos(turn), s = math.sin(turn);
        p = pivot + Offset(d.dx * c - d.dy * s, d.dx * s + d.dy * c);
      }
      // The back and the tail go with the shell; the neck stretches.
      final weight = span(p.dx, 86, 150);
      return Offset(p.dx + behind * weight, math.min(p.dy, ground));
    }

    canvas.save();
    if (along != null) {
      const step = Offset(6, 0);
      final rest = Offset(shellAt, ground - back);
      final at = along(rest), way = along(rest - step) - along(rest + step);
      canvas
        ..translate(at.dx, at.dy)
        ..rotate(way.direction)
        ..scale(-scale, scale);
    } else {
      canvas.translate(shellAt, ground - back);
    }
    canvas
      ..rotate(roll)
      ..scale(1 + swell);
    Snail.shell(canvas, shell);
    canvas.restore();

    final body = Path();
    final first = point(0);
    body.moveTo(first.dx, first.dy);
    for (var i = 1; i < 22; i += 3) {
      final a = point(i), b = point(i + 1), c = point(i + 2);
      body.cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);
    }
    Path bent(Path path) {
      if (along == null) return path;
      final out = Path();
      for (final m in path.computeMetrics()) {
        final n = (m.length / 5).ceil();
        out.addPolygon([
          for (var i = 0; i <= n; i++)
            along(m.getTangentForOffset(m.length * i / n)!.position),
        ], m.isClosed);
      }
      return out;
    }

    canvas.drawPath(bent(body..close()), Paint()..color = thread);

    // The horns grow out of the top of the head and lean with it.
    final top = point(12), front = point(15);
    final base = Offset.lerp(top, front, .28)! + const Offset(4, 13);
    final lying = 1 - out * (1 - low);
    final turn = look * 1.35 - .5 * lying;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = thread;
    for (final (tip, bend, late) in const [
      (Offset(27, -66), Offset(12, -28), 0.0),
      (Offset(-33, -60), Offset(-7, -26), .22),
    ]) {
      final long = Curves.easeInOut.transform(
        (horns * 1.22 - late).clamp(0, 1),
      );
      if (long == 0) continue;
      Offset turned(Offset o) {
        final c = math.cos(turn), s = math.sin(turn);
        return base + Offset(o.dx * c - o.dy * s, o.dx * s + o.dy * c) * long;
      }

      final a = turned(bend), b = turned(tip);
      canvas
        ..drawPath(
          bent(
            Path()
              ..moveTo(base.dx, base.dy)
              ..quadraticBezierTo(a.dx, a.dy, b.dx, b.dy),
          ),
          line..strokeWidth = mix(9, 12, long) * scale,
        )
        ..drawCircle(
          along?.call(b) ?? b,
          mix(6, 12.5, long) * scale,
          Paint()..color = thread,
        );
    }
  }
}
