import 'package:flutter/material.dart';

import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/widget_stage.dart';
import '../../prototype/y_mark.dart';
import 'block_style.dart';

class BlockWidgetPreview extends StatelessWidget {
  const BlockWidgetPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final s = SampleScope.of(context);
    final c = BlockColors.of(context);
    return WidgetStage(
      wallpaper: dark ? const Color(0xFF332F38) : const Color(0xFFB3AAB8),
      tile: dark ? const Color(0xFF443F4A) : const Color(0xFFC6BFCA),
      caption: dark ? const Color(0xFFD3CDD8) : const Color(0xFF17141A),
      wide: _Block(
        step: s.nextStep,
        size: 29,
        lines: 2,
        trailing: Container(
          width: 56,
          height: 50,
          margin: const EdgeInsets.only(left: 8),
          decoration: BoxDecoration(
            color: c.slip,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(child: YMark(size: 26, color: c.onSlip)),
        ),
      ),
      small: _Block(step: s.nextStep, size: 23, lines: 3),
      hidden: const _Block(step: 'Your next step is ready', size: 23, lines: 3),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.step,
    required this.size,
    required this.lines,
    this.trailing,
  });
  final String step;
  final double size;
  final int lines;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tone = BlockColors.of(context).tone(SampleScope.of(context));
    return Container(
      color: tone.fill,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              step,
              maxLines: lines,
              overflow: TextOverflow.ellipsis,
              style: blockDisplay(size, color: tone.ink),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: tone.button,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(PIcon.play(context), size: 22, color: tone.onButton),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Resume',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.fade,
                          style: blockType(
                            16,
                            weight: 680,
                            height: 1.1,
                            color: tone.onButton,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ],
      ),
    );
  }
}
