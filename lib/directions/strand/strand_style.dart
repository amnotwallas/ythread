import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/strings.dart';
import '../../prototype/y_mark.dart';

/// Direction A. The thread is the interface: a single line at a fixed x runs
/// through every screen. Solid is done, thick is now, dotted is ahead, and a
/// thought is a branch.
class StrandColors {
  const StrandColors._({
    required this.ground,
    required this.raised,
    required this.ink,
    required this.quiet,
    required this.rule,
    required this.thread,
    required this.onThread,
    required this.branch,
    required this.wash,
  });

  final Color ground, raised, ink, quiet, rule, thread, onThread, branch, wash;

  static const light = StrandColors._(
    ground: Color(0xFFF3F6F4),
    raised: Color(0xFFFFFFFF),
    ink: Color(0xFF15201B),
    quiet: Color(0xFF55635C),
    rule: Color(0xFFD5DDD8),
    thread: Color(0xFF1C6A4A),
    onThread: Color(0xFFFFFFFF),
    branch: Color(0xFF9A5312),
    wash: Color(0xFFDFEAE3),
  );

  static const dark = StrandColors._(
    ground: Color(0xFF0E1411),
    raised: Color(0xFF18211C),
    ink: Color(0xFFE6ECE8),
    quiet: Color(0xFF9BABA2),
    rule: Color(0xFF29342E),
    thread: Color(0xFF79C79F),
    onThread: Color(0xFF07150E),
    branch: Color(0xFFE2A465),
    wash: Color(0xFF1D2B24),
  );

  static StrandColors of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? dark : light;
}

/// x position of the thread, and where content hangs off it.
const threadX = 34.0;
const hang = 64.0;
const edge = 20.0;

TextStyle strandType(
  double size, {
  double weight = 420,
  double? height,
  Color? color,
  double spacing = 0,
}) => TextStyle(
  fontFamily: 'AtkinsonNext',
  fontSize: size,
  height: height ?? 1.4,
  color: color,
  letterSpacing: spacing,
  fontVariations: [FontVariation('wght', weight)],
);

class StrandTheme extends StatelessWidget {
  const StrandTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final c = StrandColors.of(context);
    final dark = base.brightness == Brightness.dark;
    return Theme(
      data: base.copyWith(
        scaffoldBackgroundColor: c.ground,
        splashFactory: isIOS(context) ? NoSplash.splashFactory : null,
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: c.thread,
              brightness: base.brightness,
            ).copyWith(
              primary: c.thread,
              onPrimary: c.onThread,
              surface: c.ground,
              onSurface: c.ink,
              outline: c.rule,
            ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: c.branch,
          selectionHandleColor: c.branch,
          selectionColor: c.branch.withValues(alpha: .25),
        ),
      ),
      child: AnnotatedRegion(
        value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarContrastEnforced: false,
            ),
        child: DefaultTextStyle(
          style: strandType(17, color: c.ink),
          child: child,
        ),
      ),
    );
  }
}

/// Pushes a screen inside this direction, using the platform's transition.
Future<void> strandPush(BuildContext context, Widget screen) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => StrandTheme(child: screen)));

enum Strand { none, done, now, ahead }

enum Knot { none, done, ahead, branch }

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
    this.padding = const EdgeInsets.fromLTRB(hang, 0, edge, 0),
  });

  final Widget child;
  final Strand above, below;
  final Knot knot;
  final double knotY;

  /// Where the thread begins, for rows that sit under the status bar.
  final double from;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RowPainter(
      StrandColors.of(context),
      above,
      below,
      knot,
      knotY,
      from,
    ),
    child: Padding(padding: padding, child: child),
  );
}

class _RowPainter extends CustomPainter {
  _RowPainter(this.c, this.above, this.below, this.knot, this.knotY, this.from);
  final StrandColors c;
  final Strand above, below;
  final Knot knot;
  final double knotY;
  final double from;

  static const thin = 2.5;
  static const thick = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final split = knot == Knot.none ? from : knotY;
    if (from > 0) {
      canvas.drawCircle(
        Offset(threadX, from),
        thin / 2,
        Paint()..color = c.thread,
      );
    }
    if (split > from) _segment(canvas, above, from, split);
    _segment(canvas, below, split, size.height);
    final at = Offset(threadX, knotY);
    switch (knot) {
      case Knot.none:
        break;
      case Knot.done:
        canvas.drawCircle(at, 6, Paint()..color = c.thread);
      case Knot.ahead:
        canvas.drawCircle(at, 6.5, Paint()..color = c.ground);
        canvas.drawCircle(
          at,
          5.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = c.quiet,
        );
      case Knot.branch:
        // Leaves the thread above and reaches the row's own knot.
        canvas.drawPath(
          Path()
            ..moveTo(threadX, knotY - 24)
            ..cubicTo(
              threadX,
              knotY - 8,
              threadX + 6,
              knotY,
              threadX + 22,
              knotY,
            ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = thin
            ..strokeCap = StrokeCap.round
            ..color = c.branch,
        );
        canvas.drawCircle(
          Offset(threadX + 22, knotY),
          5,
          Paint()..color = c.branch,
        );
    }
  }

  void _segment(Canvas canvas, Strand s, double y0, double y1) {
    switch (s) {
      case Strand.none:
        return;
      case Strand.done:
        canvas.drawRect(
          Rect.fromLTRB(threadX - thin / 2, y0, threadX + thin / 2, y1),
          Paint()..color = c.thread,
        );
      case Strand.ahead:
        final p = Paint()..color = c.quiet.withValues(alpha: .7);
        for (var y = y0 + 4; y < y1; y += 8) {
          canvas.drawCircle(Offset(threadX, y), 1.4, p);
        }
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
      o.above != above ||
      o.below != below ||
      o.knot != knot ||
      o.knotY != knotY ||
      o.from != from;
}

/// The one prominent action on a screen.
class StrandButton extends StatelessWidget {
  const StrandButton({
    super.key,
    required this.label,
    this.icon,
    required this.onTap,
  });
  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return PressDip(
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: c.thread,
          foregroundColor: c.onThread,
          minimumSize: const Size.fromHeight(60),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: strandType(19, weight: 640, height: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 24),
              const SizedBox(width: 10),
            ],
            Flexible(child: Text(label, textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }
}

class StrandTextButton extends StatelessWidget {
  const StrandTextButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
    this.align,
  });
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final Alignment? align;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: color ?? StrandColors.of(context).ink,
      minimumSize: const Size(48, 48),
      alignment: align,
      padding: EdgeInsets.symmetric(horizontal: align == null ? 12 : 0),
      textStyle: strandType(16.5, weight: 560, height: 1.25),
    ),
    child: Text(label),
  );
}

class StrandIconButton extends StatelessWidget {
  const StrandIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    tooltip: label,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    icon: Icon(icon, size: 24, color: StrandColors.of(context).ink),
  );
}

/// Quick capture entry. The y mark is the action: a thought branches off.
class StrandCaptureButton extends StatelessWidget {
  const StrandCaptureButton({
    super.key,
    required this.onTap,
    this.size = 60,
    this.color,
  });
  final VoidCallback onTap;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return PressDip(
      scale: .95,
      child: Semantics(
        button: true,
        label: context.tr('Capture a thought'),
        child: Material(
          color: color ?? c.wash,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: YMark(
                  size: size / 2,
                  color: c.thread,
                  branchColor: c.branch,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
