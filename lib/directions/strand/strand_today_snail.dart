import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import 'strand_opening.dart';
import 'strand_snail.dart';
import 'strand_style.dart';

/// The snail stands on the bottom piece, outside its bounds, where taps do not
/// reach it. Today owns that spot and passes them on.
class SnailTouch extends ChangeNotifier {
  void call() => notifyListeners();
}

typedef _Pose = ({double grow, double head, double tilt, double swell});

/// Seconds since the gesture began, and the pose it began from.
typedef _Gesture = _Pose Function(double t, _Pose from);

/// Asleep in its shell while the task is paused, looking out while it runs. It
/// answers a touch and a finished step, and never moves by itself.
class TodaySnail extends StatefulWidget {
  const TodaySnail({
    super.key,
    required this.awake,
    required this.step,
    required this.touch,
  });

  final bool awake;

  /// Changes when a step is completed; null when there is nothing to undo.
  final Object? step;
  final SnailTouch touch;

  static const _scale = .37;
  static const width = Snail.width * _scale;
  static const height = Snail.height * _scale;

  /// From the right edge of the bottom piece.
  static const right = 40.0;

  @override
  State<TodaySnail> createState() => _TodaySnailState();
}

class _TodaySnailState extends State<TodaySnail>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController.unbounded(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _gesture = null;
    });
  _Gesture? _gesture;
  late _Pose _from = _rest;

  static _Pose _still(bool awake) =>
      (grow: awake ? 1 : 0, head: awake ? 1 : 0, tilt: 0, swell: 0);

  _Pose get _rest => _still(widget.awake);

  _Pose get _pose => _gesture?.call(_c.value, _from) ?? _rest;

  void _play(_Gesture gesture, double seconds, _Pose from) {
    _from = from;
    _gesture = gesture;
    _c
      ..value = 0
      ..animateTo(
        seconds,
        duration: Duration(milliseconds: (seconds * 1000).round()),
      );
  }

  void _touched() {
    // One answer at a time: tapping again does not hurry it.
    if (_gesture != null || reduceMotion(context)) return;
    widget.awake ? _play(_hide, 3.6, _rest) : _play(_peek, 3.4, _rest);
  }

  @override
  void initState() {
    super.initState();
    widget.touch.addListener(_touched);
  }

  @override
  void didUpdateWidget(TodaySnail old) {
    super.didUpdateWidget(old);
    if (old.touch != widget.touch) {
      old.touch.removeListener(_touched);
      widget.touch.addListener(_touched);
    }
    final calm = reduceMotion(context);
    if (old.awake != widget.awake) {
      // The buttons win: leave from wherever the last gesture had got to.
      final now = _gesture?.call(_c.value, _from) ?? _still(old.awake);
      if (calm) {
        _c.stop();
        _gesture = null;
      } else {
        widget.awake ? _play(_wake, 1.5, now) : _play(_sleep, .9, now);
      }
    } else if (widget.awake &&
        !calm &&
        _gesture == null &&
        widget.step != null &&
        !identical(old.step, widget.step)) {
      _play(_nod, 1.35, _rest);
    }
  }

  @override
  void dispose() {
    widget.touch.removeListener(_touched);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final p = _pose;
      return CustomPaint(
        size: const Size(TodaySnail.width, TodaySnail.height),
        painter: SnailPainter(
          StrandColors.of(context),
          SnailPose(
            x: 0,
            ground: TodaySnail.height,
            scale: TodaySnail._scale,
            shellAt: Snail.shellX,
            grow: p.grow,
            head: p.head,
            tilt: p.tilt,
            swell: p.swell,
          ),
          nameOpacity: 0,
        ),
      );
    },
  );
}

double _go(double t, double from, double to) =>
    Motion.calm.transform(span(t, from, to));

/// The shell gives a little under the finger.
double _press(double t) => -.022 * math.sin(math.pi * span(t, 0, .5));

_Pose _wake(double t, _Pose from) => (
  grow: mix(from.grow, 1, _go(t, .4, 1.5)),
  head: mix(
    mix(from.head, math.max(from.head, .4), _go(t, 0, .6)),
    1,
    _go(t, .45, 1.5),
  ),
  tilt: from.tilt * (1 - _go(t, 0, .5)),
  swell: from.swell * (1 - _go(t, 0, .3)),
);

/// The head goes in after the neck, not before it.
_Pose _sleep(double t, _Pose from) {
  final gone = _go(t, 0, .9);
  return (
    grow: from.grow * (1 - gone),
    head: from.head * (1 - math.pow(gone, 3)),
    tilt: from.tilt * (1 - gone),
    swell: from.swell * (1 - gone),
  );
}

/// Asleep: looks one way, then the other, and goes back to sleep.
_Pose _peek(double t, _Pose _) => (
  grow: 0,
  head: .4 * (_go(t, .1, .85) - _go(t, 2.75, 3.4)),
  tilt:
      -.3 * _go(t, .75, 1.3) + .6 * _go(t, 1.45, 2.2) - .3 * _go(t, 2.35, 2.9),
  swell: _press(t),
);

/// Awake: draws into its shell, checks, and comes back out.
_Pose _hide(double t, _Pose _) {
  final gone = _go(t, 0, .65);
  return (
    grow: t < 1 ? 1 - gone : _go(t, 2.5, 3.6),
    head: t < 1
        ? 1 - math.pow(gone, 3).toDouble()
        : mix(.4 * _go(t, 1.15, 1.75), 1, _go(t, 2.55, 3.6)),
    tilt: -.26 * _go(t, 1.65, 2.1) + .26 * _go(t, 2.25, 2.8),
    swell: _press(t) + .03 * math.sin(math.pi * span(t, .4, 1.1)),
  );
}

/// One nod for a finished step.
_Pose _nod(double t, _Pose _) => (
  grow: 1,
  head: 1,
  tilt: -.27 * _go(t, .1, .6) + .27 * _go(t, .65, 1.35),
  swell: 0,
);
