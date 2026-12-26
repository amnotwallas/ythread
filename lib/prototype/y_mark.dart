import 'package:flutter/material.dart';

/// The yThread mark: one long thread, and a shorter path that comes back to it.
class YMark extends StatelessWidget {
  const YMark({
    super.key,
    this.size = 24,
    required this.color,
    this.branchColor,
    this.weight = 2.6,
  });

  final double size;
  final Color color;
  final Color? branchColor;
  final double weight;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _YMarkPainter(color, branchColor ?? color, weight),
  );
}

class _YMarkPainter extends CustomPainter {
  _YMarkPainter(this.color, this.branchColor, this.weight);
  final Color color;
  final Color branchColor;
  final double weight;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = weight;
    canvas.drawPath(
      Path()
        ..moveTo(6.3, 4.4)
        ..cubicTo(6.6, 8.6, 8.8, 12.4, 13.2, 14),
      stroke..color = branchColor,
    );
    canvas.drawPath(
      Path()
        ..moveTo(17.9, 4.4)
        ..cubicTo(16.6, 9, 13.9, 13.8, 11.8, 16.9)
        ..cubicTo(10.4, 19, 9, 19.8, 6.4, 19.7),
      stroke..color = color,
    );
  }

  @override
  bool shouldRepaint(_YMarkPainter old) =>
      old.color != color ||
      old.branchColor != branchColor ||
      old.weight != weight;
}
