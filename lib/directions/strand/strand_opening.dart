import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/strings.dart';
import 'strand_shell.dart';
import 'strand_snail.dart';
import 'strand_style.dart';

double span(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);

double mix(double a, double b, double t) => lerpDouble(a, b, t)!;

/// Calm progress between two moments.
double ease(double t, double from, double to) =>
    Motion.calm.transform(span(t, from, to));

/// For movement that starts and ends at rest, such as following the thread.
const travel = Cubic(.6, 0, .25, 1);

/// Overshoots a little, then settles.
double pop(double t) => t <= 0
    ? 0
    : t >= 1
    ? 1
    : 1 + 2.4 * math.pow(t - 1, 3) + 1.4 * math.pow(t - 1, 2);

/// The system's launch screen shows the sleeping snail over the first frames,
/// so wait for it to leave before moving.
Future<void> afterLaunch() async {
  await WidgetsBinding.instance.endOfFrame;
  await Future<void>.delayed(const Duration(milliseconds: 250));
}

Route<void> fadeTo(BuildContext context, Widget screen) => PageRouteBuilder(
  transitionDuration: motion(context, Motion.resize),
  pageBuilder: (_, _, _) => StrandTheme(child: screen),
  transitionsBuilder: (_, a, _, child) =>
      FadeTransition(opacity: a, child: child),
);

/// Clears the logo before Today comes in, so two snails are never seen at once.
Route<void> _clearTo(BuildContext context, Widget screen) => PageRouteBuilder(
  transitionDuration: motion(context, Motion.resize),
  pageBuilder: (_, _, _) => StrandTheme(child: screen),
  transitionsBuilder: (context, a, _, child) => FadeTransition(
    opacity: a.drive(CurveTween(curve: const Interval(0, .4))),
    child: ColoredBox(
      color: StrandColors.of(context).ground,
      child: FadeTransition(
        opacity: a.drive(CurveTween(curve: const Interval(.4, 1))),
        child: child,
      ),
    ),
  ),
);

/// Every launch after the first: the snail wakes up and carries its name, a
/// little faster than in the welcome, and Today opens.
class StrandLoading extends StatefulWidget {
  const StrandLoading({super.key});

  @override
  State<StrandLoading> createState() => _StrandLoadingState();
}

class _StrandLoadingState extends State<StrandLoading>
    with SingleTickerProviderStateMixin {
  /// The last letter lands at 2.6. The rest is time to read the name.
  static const _seconds = 3.15;
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2350),
  );

  bool _left = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    await afterLaunch();
    if (!mounted) return;
    if (reduceMotion(context)) {
      _c.value = 1;
      await Future<void>.delayed(const Duration(milliseconds: 800));
    } else {
      await _c.forward().orCancel.catchError((_) {});
    }
    _leave();
  }

  /// At the end, or as soon as someone touches the screen.
  void _leave() {
    if (!mounted || _left) return;
    _left = true;
    unawaited(
      Navigator.of(context)
          .pushReplacement(_clearTo(context, const StrandShell())),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Semantics(
      label: context.tr('Opening yThread'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _leave,
        child: LayoutBuilder(
          builder: (context, box) {
            final stage = Stage(box.biggest, MediaQuery.viewPaddingOf(context));
            return AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value * _seconds;
                return CustomPaint(
                  size: Size.infinite,
                  painter: SnailPainter(
                    StrandColors.of(context),
                    stage.opening(t),
                    name: t,
                  ),
                );
              },
            );
          },
        ),
      ),
    ),
  );
}

/// Where the snail is and what it is doing.
class SnailPose {
  const SnailPose({
    required this.x,
    required this.ground,
    required this.scale,
    required this.shellAt,
    this.grow = 1,
    this.head = 1,
    this.tilt = 0,
    this.swell = 0,
  });
  final double x, ground, scale, shellAt, grow, head, tilt, swell;
}

class SnailPainter extends CustomPainter {
  SnailPainter(this.c, this.p, {this.name = 0, this.nameOpacity = 1});
  final StrandColors c;
  final SnailPose p;

  /// Seconds after opening, which is what the letters fall by.
  final double name, nameOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(p.x, p.ground - Snail.bottom * p.scale)
      ..scale(p.scale);
    Snail.paint(
      canvas,
      thread: c.thread,
      shell: c.branch,
      shellAt: p.shellAt,
      grow: p.grow,
      head: p.head,
      tilt: p.tilt,
      swell: p.swell,
    );
    if (nameOpacity <= 0) return;
    for (final (i, letter) in SnailName.letters.indexed) {
      final start = 1.75 + i * .075;
      final fall = span(name, start, start + .4);
      if (fall == 0) break;
      final down = mix(Motion.ease.transform(fall), pop(fall), .6);
      canvas.drawPath(
        letter.shift(Offset(0, SnailName.baseline - 190 * (1 - down))),
        Paint()
          ..color = c.ink.withValues(
            alpha: c.ink.a * span(fall, 0, .25) * nameOpacity,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(SnailPainter o) =>
      o.p != p || o.c != c || o.name != name || o.nameOpacity != nameOpacity;
}

/// Measures for one screen size. The scene is drawn for 390 by 844 and scaled.
class Stage {
  Stage(this.size, this.pad);
  final Size size;
  final EdgeInsets pad;

  late final f = math
      .min(size.width / 390, size.height / 844)
      .clamp(.7, 1.45)
      .toDouble();
  late final left = (size.width - 390 * f) / 2;
  late final ground = size.height * .5;
  late final scale = .9 * f;

  /// Shell position on the third page, measured on that page.
  late final shell = left + 285 * f;

  // Loading. Asleep, the size is fixed so that it matches the launch screens.
  static const _asleepScale = .8;
  late final _bed = size.height / 2 + 63;

  /// The snail [t] seconds after opening: asleep, looking out, rising and then
  /// stretching while its name lands on its back.
  SnailPose opening(double t) {
    final grow = travel.transform(span(t, .85, 1.45));
    final stretch = travel.transform(span(t, 1.4, 2.05));
    final shellAt = mix(Snail.shellX, SnailName.shellX, stretch);
    final width = shellAt + 95;
    final awake = mix(Snail.width * scale, 338 * f, stretch) / width;
    final peek = .36 * pop(span(t, .25, .55));
    final around = t < .95
        ? Motion.ease.transform(span(t, .48, .62)) -
              2 * travel.transform(span(t, .64, .8)) +
              travel.transform(span(t, .82, .94))
        : 0.0;
    final atName =
        Motion.ease.transform(span(t, 1.75, 2)) -
        travel.transform(span(t, 2.3, 2.6));
    return SnailPose(
      x: mix(
        size.width / 2 - Snail.asleepX * _asleepScale,
        (size.width - width * awake) / 2,
        grow,
      ),
      ground: _bed,
      scale: mix(_asleepScale, awake, grow),
      shellAt: shellAt,
      grow: grow,
      head: mix(peek, 1, pop(span(t, .9, 1.5))),
      tilt:
          .157 * around -
          .175 * math.sin(math.pi * span(t, .9, 1.5)) +
          .157 * atName,
      swell: .06 * math.sin(math.pi * span(t, 2.28, 2.55)),
    );
  }

  // First step.
  late final formScale = .56 * f;
  late final formTop =
      pad.top +
      60 +
      Snail.height * formScale +
      math.max(0, size.height - 700) * .18;
  late final formWidth = math.min(size.width - 40, 520.0);
  late final formLeft = (size.width - formWidth) / 2;
}
