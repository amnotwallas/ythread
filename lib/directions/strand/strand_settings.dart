import 'package:flutter/material.dart';

import '../../prototype/platform.dart';
import '../../prototype/review_home.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/settings_model.dart';
import '../../prototype/strings.dart';
import 'strand_language.dart';
import 'strand_dock.dart';
import 'strand_style.dart';

class StrandSettings extends StatelessWidget {
  const StrandSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);

    Widget row(SettingRow r) {
      final label = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(r.title),
            style: strandType(17.5, weight: 480, height: 1.3),
          ),
          if (r.detail != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                context.tr(r.detail!),
                style: strandType(15, color: c.quiet),
              ),
            ),
        ],
      );
      const pad = EdgeInsets.fromLTRB(hang, 13, edge, 13);
      return switch (r) {
        ThemeSetting() => Padding(
          padding: pad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label,
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    selectedBackgroundColor: c.wash,
                    selectedForegroundColor: c.thread,
                    foregroundColor: c.ink,
                    side: BorderSide(color: c.rule),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: strandType(16, weight: 560, height: 1.2),
                  ),
                  segments: [
                    for (final e in themeLabels.entries)
                      ButtonSegment(
                        value: e.key,
                        label: Text(context.tr(e.value)),
                      ),
                  ],
                  selected: {s.themeMode},
                  onSelectionChanged: (v) =>
                      s.update(() => s.themeMode = v.first),
                ),
              ),
            ],
          ),
        ),
        ValueSetting(:final value) => InkWell(
          onTap: r is LanguageSetting
              ? () => showStrandLanguage(context)
              : () {},
          child: Padding(
            padding: pad,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16,
              runSpacing: 2,
              children: [
                label,
                Text(
                  languages.containsValue(value) ? value : context.tr(value),
                  style: strandType(17, color: c.quiet, height: 1.35),
                ),
              ],
            ),
          ),
        ),
        SwitchSetting(:final value, :final onChanged) => MergeSemantics(
          child: InkWell(
            onTap: () => onChanged(!value),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(hang, 7, edge - 4, 7),
              child: Row(
                children: [
                  Expanded(child: label),
                  const SizedBox(width: 12),
                  Switch.adaptive(
                    value: value,
                    onChanged: onChanged,
                    activeTrackColor: c.thread,
                    inactiveThumbColor: isIOS(context) ? null : c.quiet,
                    inactiveTrackColor: c.rule,
                  ),
                ],
              ),
            ),
          ),
        ),
        ActionSetting() => InkWell(
          onTap: r.title == 'All screens'
              ? () => Navigator.of(context).pushNamed('/review')
              : () {},
          child: Padding(
            padding: pad,
            child: Row(
              children: [
                Expanded(child: label),
                Icon(PIcon.forward(context), size: 20, color: c.quiet),
              ],
            ),
          ),
        ),
      };
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.ground,
        surfaceTintColor: Colors.transparent,
        title: Text(context.tr('Settings'), style: strandType(19, weight: 640)),
      ),
      extendBody: true,
      bottomNavigationBar: const StrandDock.step(),
      body: Builder(
        builder: (context) => ListView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 12,
          ),
          children: [
            for (final (title, rows) in [
              ...settingsFor(s),
              if (allScreens)
                (
                  'Prototype',
                  const [
                    ActionSetting(
                      'All screens',
                      'For design review. Not part of the app.',
                    ),
                  ],
                ),
            ]) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(hang, 22, edge, 4),
                child: Semantics(
                  header: true,
                  child: Text(
                    context.tr(title),
                    style: strandType(16, weight: 640, color: c.thread),
                  ),
                ),
              ),
              for (final r in rows) row(r),
            ],
          ],
        ),
      ),
    );
  }
}
