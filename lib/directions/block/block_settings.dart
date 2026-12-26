import 'package:flutter/material.dart';

import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/settings_model.dart';
import 'block_style.dart';

class BlockSettings extends StatelessWidget {
  const BlockSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    final tone = c.tone(s);
    const pad = EdgeInsets.symmetric(horizontal: blockEdge, vertical: 13);

    Widget label(SettingRow r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(r.title, style: blockType(17, weight: 520, height: 1.3)),
        if (r.detail != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(r.detail!, style: blockType(14.5, color: c.quiet)),
          ),
      ],
    );

    Widget row(SettingRow r) => switch (r) {
      // Appearance is chosen by looking, so each option is a sample block.
      ThemeSetting() => Padding(
        padding: const EdgeInsets.fromLTRB(blockEdge, 8, blockEdge, 12),
        child: Row(
          children: [
            for (final (i, e) in themeLabels.entries.indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _ThemeSample(
                  mode: e.key,
                  label: e.value,
                  selected: s.themeMode == e.key,
                  onTap: () => s.update(() => s.themeMode = e.key),
                ),
              ),
            ],
          ],
        ),
      ),
      ValueSetting(:final value) => InkWell(
        onTap: () {},
        child: Padding(
          padding: pad,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            children: [
              label(r),
              Text(value, style: blockType(16, color: c.quiet, height: 1.35)),
            ],
          ),
        ),
      ),
      SwitchSetting(:final value, :final onChanged) => MergeSemantics(
        child: InkWell(
          onTap: () => onChanged(!value),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(blockEdge, 7, blockEdge - 4, 7),
            child: Row(
              children: [
                Expanded(child: label(r)),
                const SizedBox(width: 12),
                Switch.adaptive(
                  value: value,
                  onChanged: onChanged,
                  activeTrackColor: c.accent,
                  inactiveThumbColor: isIOS(context) ? null : c.quiet,
                  inactiveTrackColor: c.rule,
                ),
              ],
            ),
          ),
        ),
      ),
      ActionSetting() => InkWell(
        onTap: () {},
        child: Padding(
          padding: pad,
          child: Row(
            children: [
              Expanded(child: label(r)),
              Icon(PIcon.forward(context), size: 20, color: c.quiet),
            ],
          ),
        ),
      ),
    };

    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.ground,
        surfaceTintColor: Colors.transparent,
        titleSpacing: Navigator.of(context).canPop() ? 0 : blockEdge,
        title: Text('Settings', style: blockType(18, weight: 660)),
      ),
      bottomNavigationBar: Semantics(
        button: true,
        label: 'Current step: ${s.nextStep}. Go back to it.',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => Navigator.of(context).maybePop(),
          child: Container(
            decoration: BoxDecoration(
              color: tone.fill,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              blockEdge,
              16,
              blockEdge,
              MediaQuery.viewPaddingOf(context).bottom + 14,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.nextStep,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: blockDisplay(21, weight: 680, color: tone.ink),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(PIcon.play(context), size: 26, color: tone.ink),
              ],
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          for (final (title, rows) in settingsFor(s)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(blockEdge, 20, blockEdge, 4),
              child: Semantics(
                header: true,
                child: Text(title, style: blockDisplay(26, weight: 680)),
              ),
            ),
            for (final r in rows) row(r),
          ],
        ],
      ),
    );
  }
}

class _ThemeSample extends StatelessWidget {
  const _ThemeSample({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    Widget half(BlockColors k) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 4, child: ColoredBox(color: k.ground)),
          Expanded(flex: 5, child: ColoredBox(color: k.running.fill)),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          children: [
            Container(
              height: 74,
              clipBehavior: Clip.antiAlias,
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? c.accent : c.rule,
                  width: selected ? 3 : 1,
                ),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  if (mode != ThemeMode.dark) half(BlockColors.light),
                  if (mode != ThemeMode.light) half(BlockColors.dark),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                label,
                style: blockType(
                  15.5,
                  weight: selected ? 660 : 460,
                  color: selected ? c.ink : c.quiet,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
