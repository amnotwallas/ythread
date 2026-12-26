import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_flow.dart';
import 'strand_style.dart';

/// The one piece at the bottom of the app: the step you are on, the three
/// places, and a way to set a thought aside. Each keeps its position, so the
/// hand learns it once.
class StrandDock extends StatelessWidget {
  const StrandDock({
    super.key,
    required int this.index,
    required ValueChanged<int> this.onSelect,
  });

  /// For screens that are not one of the three places, such as Settings.
  const StrandDock.step({super.key}) : index = null, onSelect = null;

  final int? index;
  final ValueChanged<int>? onSelect;

  static const _row = 60.0;
  static const _pad = 8.0;
  static const _outer = 30.0;
  static const _inner = _outer - _pad;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;

    void open() {
      s.start();
      strandPush(context, const StrandFocus());
    }

    const capture = _CaptureButton();
    return Stack(
      children: [
        // Lists dissolve before they reach the piece.
        Positioned.fill(
          child: IgnorePointer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [c.ground.withValues(alpha: 0), c.ground],
                    ),
                  ),
                ),
                Expanded(child: ColoredBox(color: c.ground)),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            14,
            12,
            math.max(12, inset + (isIOS(context) ? -8 : 2)),
          ),
          child: Center(
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 560),
              decoration: BoxDecoration(
                color: c.raised,
                borderRadius: BorderRadius.circular(_outer),
                border: Border.all(color: c.rule),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A15201B),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(_pad),
              child: Material(
                type: MaterialType.transparency,
                child: index == null
                    ? Row(
                        children: [
                          Expanded(child: _Step(onTap: open)),
                          const SizedBox(width: 6),
                          capture,
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedSwitcher(
                            duration: motion(context, Motion.swap),
                            switchInCurve: Motion.ease,
                            child: index == 0
                                // Today already shows the step in large type.
                                ? StrandButton(
                                    label: context.tr(
                                      s.running ? 'Keep going' : 'Resume',
                                    ),
                                    icon: PIcon.play(context),
                                    radius: _inner,
                                    onTap: open,
                                  )
                                : _Step(onTap: open),
                          ),
                          const SizedBox(height: _pad),
                          Row(
                            children: [
                              Expanded(
                                child: _Places(
                                  index: index!,
                                  onSelect: onSelect!,
                                  waiting: s.captures.length,
                                ),
                              ),
                              const SizedBox(width: 6),
                              capture,
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The active step, on every screen that is not about it.
class _Step extends StatelessWidget {
  const _Step({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    return Semantics(
      button: true,
      label: context.tr('Current step: {0}. Open focus.', [
        context.tr(s.nextStep),
      ]),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StrandDock._inner),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: StrandDock._row),
          child: Padding(
            // Lines the play button up with the capture button below it.
            padding: const EdgeInsets.only(left: 12, right: 7),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(s.running ? 'Now' : 'Paused'),
                        style: strandType(
                          13.5,
                          weight: 600,
                          height: 1.2,
                          color: c.thread,
                        ),
                      ),
                      Text(
                        context.tr(s.nextStep),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: strandType(16, weight: 620, height: 1.25),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: c.thread,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(PIcon.play(context), size: 23, color: c.onThread),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Places extends StatelessWidget {
  const _Places({
    required this.index,
    required this.onSelect,
    required this.waiting,
  });
  final int index;
  final ValueChanged<int> onSelect;

  /// Thoughts in the inbox.
  final int waiting;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final radius = BorderRadius.circular(StrandDock._inner);

    Widget place(int i, String name, IconData Function({bool on}) icon) {
      final on = i == index;
      final count = i == 2 ? waiting : 0;
      final color = on ? c.thread : c.quiet;
      final label = context.tr(name);
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: count > 0 ? '$label, $count' : label,
          excludeSemantics: true,
          child: InkWell(
            onTap: () => onSelect(i),
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: StrandDock._row),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Badge(
                    isLabelVisible: count > 0,
                    backgroundColor: c.branch,
                    textColor: c.raised,
                    label: Text('$count'),
                    child: Icon(icon(on: on), size: 24, color: color),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: strandType(
                      13,
                      weight: on ? 680 : 560,
                      height: 1.2,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Three labels share one row, so they grow less than reading text.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: motion(context, Motion.swap),
              curve: Motion.ease,
              alignment: AlignmentDirectional(index - 1, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / 3,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.wash,
                    borderRadius: radius,
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              place(0, 'Today', ({on = false}) => PIcon.today(context, on: on)),
              place(
                1,
                'Agenda',
                ({on = false}) => PIcon.agenda(context, on: on),
              ),
              place(2, 'Inbox', ({on = false}) => PIcon.inbox(context, on: on)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Softer than the step's own button, which stays the main action.
class _CaptureButton extends StatelessWidget {
  const _CaptureButton();

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final radius = BorderRadius.circular(StrandDock._inner);
    return PressDip(
      scale: .95,
      child: Semantics(
        button: true,
        label: context.tr('Capture a thought'),
        child: Material(
          color: c.branchWash,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: () => showStrandCapture(context),
            child: SizedBox.square(
              dimension: StrandDock._row,
              child: Icon(PIcon.add(context), size: 28, color: c.branch),
            ),
          ),
        ),
      ),
    );
  }
}
