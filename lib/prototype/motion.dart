import 'package:flutter/material.dart';

/// Shared motion values. Entrances are slower than exits, everything
/// decelerates, and every use must go through [motion] so that the system
/// "remove animations" setting is respected.
abstract final class Motion {
  static const ease = Cubic(0.22, 1, 0.36, 1);

  /// For the snail. Starts and ends at rest and never overshoots.
  static const calm = Cubic(.45, .05, .4, 1);

  static const press = Duration(milliseconds: 80);
  static const release = Duration(milliseconds: 150);
  static const swap = Duration(milliseconds: 250);
  static const resize = Duration(milliseconds: 420);
  static const place = Duration(seconds: 1);
  static const sheetIn = Duration(milliseconds: 400);
  static const sheetOut = Duration(milliseconds: 250);
}

bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

Duration motion(BuildContext context, Duration d) =>
    reduceMotion(context) ? Duration.zero : d;

/// Dips slightly under the finger, then settles.
class PressDip extends StatefulWidget {
  const PressDip({super.key, required this.child, this.scale = 0.97});
  final Widget child;
  final double scale;

  @override
  State<PressDip> createState() => _PressDipState();
}

class _PressDipState extends State<PressDip> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setState(() => _down = true),
    onPointerUp: (_) => setState(() => _down = false),
    onPointerCancel: (_) => setState(() => _down = false),
    child: AnimatedScale(
      scale: _down && !reduceMotion(context) ? widget.scale : 1,
      duration: _down ? Motion.press : Motion.release,
      curve: Motion.ease,
      child: widget.child,
    ),
  );
}

/// What an [AnimatedSwitcher] still shows of the past. Going back and forth
/// quickly leaves the same child on its way out more than once, and no two may
/// share a key.
List<Widget> _leaving(Widget? current, List<Widget> previous) {
  final seen = {current?.key};
  return [
    for (final w in previous.reversed)
      if (seen.add(w.key)) w,
  ].reversed.toList();
}

/// Changes one thing for another in the same spot. The old one leaves before
/// the new one comes in, so they are never read together. Needs keys.
class Relay extends StatelessWidget {
  const Relay({
    super.key,
    this.alignment = AlignmentDirectional.centerStart,
    required this.child,
  });
  final AlignmentGeometry alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motion(context, Motion.swap),
    switchInCurve: const Interval(.35, 1),
    switchOutCurve: const Interval(.6, 1),
    layoutBuilder: (current, previous) => Stack(
      alignment: alignment,
      children: [..._leaving(current, previous), ?current],
    ),
    child: child,
  );
}

/// Swaps text by lifting the old line out and settling the new one in.
class TextSwap extends StatelessWidget {
  const TextSwap(this.text, {super.key, this.style, this.maxLines});
  final String text;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motion(context, Motion.swap),
    switchInCurve: Motion.ease,
    switchOutCurve: Curves.easeOut,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.topLeft,
      children: [..._leaving(current, previous), ?current],
    ),
    transitionBuilder: (child, a) => FadeTransition(
      opacity: a,
      child: AnimatedBuilder(
        animation: a,
        builder: (_, c) =>
            Transform.translate(offset: Offset(0, 8 * (1 - a.value)), child: c),
        child: child,
      ),
    ),
    child: Text(
      text,
      key: ValueKey(text),
      style: style,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    ),
  );
}
