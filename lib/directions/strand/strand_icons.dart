import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'strand_style.dart';

/// Drawn with the round stroke of the thread, the same on every platform.
enum StrandGlyph {
  /// The snail's shell: where you return to.
  today,

  /// The thread with its knots, as in the list itself.
  agenda,

  /// A bell, with a dot while something is new.
  reminders,
  settings,
  add,
}

class StrandIcon extends StatelessWidget {
  const StrandIcon(
    this.glyph, {
    super.key,
    required this.color,
    this.size = 26,
    this.bold = false,
    this.dot,
  });

  final StrandGlyph glyph;
  final Color color;
  final double size;

  /// The place you are in.
  final bool bold;

  /// What the dot is cut out of. Null for no dot.
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(glyph, color, c.branch, bold, dot),
    );
  }
}

/// All shapes sit on a 24 by 24 grid.
class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color, this.branch, this.bold, this.dot);
  final StrandGlyph glyph;
  final Color color, branch;
  final bool bold;
  final Color? dot;

  static const _middle = Offset(12, 12);

  static final _shell = _centred(_spiral());
  static final _gear = _cog();

  static Path _spiral() {
    const turns = 2 * math.pi * 1.72, steps = 90;
    return Path()..addPolygon([
      for (var i = 0; i <= steps; i++)
        Offset.fromDirection(
          math.pi / 2 - turns * (1 - i / steps),
          1.2 + 8.6 * i / steps,
        ),
    ], false);
  }

  static final _bell = Path()
    ..moveTo(4.5, 17)
    ..cubicTo(7, 15, 6.2, 12, 6.4, 9.6)
    ..cubicTo(6.8, 6, 9, 4, 12, 4)
    ..cubicTo(15, 4, 17.2, 6, 17.6, 9.6)
    ..cubicTo(17.8, 12, 17, 15, 19.5, 17)
    ..close();

  static Path _cog() => Path()
    ..addPolygon([
      for (var tooth = 0; tooth < 8; tooth++)
        for (final (turn, reach) in const [
          (-9, 9.4),
          (9, 9.4),
          (14, 7.0),
          (31, 7.0),
        ])
          _middle +
              Offset.fromDirection(
                (tooth * 45 + turn - 90) * math.pi / 180,
                reach,
              ),
    ], true);

  static Path _centred(Path path) =>
      path.shift(_middle - path.getBounds().center);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final fill = Paint()..color = color;
    Paint stroke(double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (glyph) {
      case StrandGlyph.today:
        canvas.drawPath(_shell, stroke(bold ? 3 : 2.6));
      case StrandGlyph.agenda:
        canvas.drawLine(
          const Offset(4.5, 2.5),
          const Offset(4.5, 21.5),
          stroke(1.8),
        );
        for (final (y, end) in const [
          (5.8, 20.5),
          (12.0, 18.0),
          (18.2, 20.5),
        ]) {
          canvas.drawCircle(Offset(4.5, y), 2.5, fill);
          canvas.drawLine(
            Offset(11.5, y),
            Offset(end, y),
            stroke(bold ? 3 : 2.6),
          );
        }
      case StrandGlyph.reminders:
        final line = stroke(bold ? 2.8 : 2.4);
        canvas
          ..drawPath(_bell, line)
          ..drawLine(const Offset(10.6, 21), const Offset(13.4, 21), line);
        if (dot case final around?) {
          const at = Offset(18.6, 5);
          canvas
            ..drawCircle(at, 5.4, Paint()..color = around)
            ..drawCircle(at, 3.9, Paint()..color = branch);
        }
      case StrandGlyph.settings:
        canvas.drawPath(_gear, stroke(2.2));
        canvas.drawCircle(_middle, 2.7, stroke(2.2));
      case StrandGlyph.add:
        canvas.drawLine(
          const Offset(12, 4.5),
          const Offset(12, 19.5),
          stroke(2.7),
        );
        canvas.drawLine(
          const Offset(4.5, 12),
          const Offset(19.5, 12),
          stroke(2.7),
        );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph ||
      old.color != color ||
      old.branch != branch ||
      old.bold != bold ||
      old.dot != dot;
}
