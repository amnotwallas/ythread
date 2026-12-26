import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'strand_style.dart';

/// Drawn with the round stroke of the thread, the same on every platform.
enum StrandGlyph {
  /// The snail's shell: where you return to.
  today,

  /// The thread with its knots, as in the list itself.
  agenda,

  /// A thought branching off. Its tip carries how many are waiting.
  inbox,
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
    this.count = 0,
  });

  final StrandGlyph glyph;
  final Color color;
  final double size;

  /// The place you are in.
  final bool bold;

  /// For [StrandGlyph.inbox].
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(glyph, color, c.branch, c.raised, bold, count),
    );
  }
}

/// All shapes sit on a 24 by 24 grid.
class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(
    this.glyph,
    this.color,
    this.branch,
    this.onBranch,
    this.bold,
    this.count,
  );
  final StrandGlyph glyph;
  final Color color, branch, onBranch;
  final bool bold;
  final int count;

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
    Paint stroke(double width, [Color? other]) => Paint()
      ..color = other ?? color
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
      case StrandGlyph.inbox:
        // The numbered tip is wider than the grid, so it may reach past it.
        canvas.translate(count > 0 ? -4.6 : -.6, 0);
        canvas.drawLine(
          const Offset(6, 2.5),
          const Offset(6, 21.5),
          stroke(bold ? 3 : 2.6),
        );
        canvas.drawPath(
          Path()
            ..moveTo(6, 4.5)
            ..cubicTo(6.3, 10, 9.5, 12.5, 14.5, 12.5),
          stroke(2.6, branch),
        );
        if (count > 0) {
          _number(canvas, const Offset(21, 12.5));
        } else {
          canvas.drawCircle(
            const Offset(16.8, 12.5),
            3.6,
            Paint()..color = branch,
          );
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

  void _number(Canvas canvas, Offset at) {
    canvas.drawCircle(at, 7.6, Paint()..color = branch);
    final text = TextPainter(
      text: TextSpan(
        text: '${math.min(count, 99)}',
        style: strandType(
          count > 9 ? 9.5 : 11,
          weight: 720,
          height: 1,
          color: onBranch,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // Digits sit above the middle of their line.
    final drop = Offset(0, text.height * .1);
    text.paint(canvas, at - text.size.center(Offset.zero) + drop);
    text.dispose();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph ||
      old.color != color ||
      old.branch != branch ||
      old.bold != bold ||
      old.count != count;
}
