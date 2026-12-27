import 'package:flutter/material.dart';

import '../../prototype/review_home.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/settings_model.dart';
import '../../prototype/strings.dart';
import 'strand_language.dart';
import 'strand_privacy.dart';
import 'strand_style.dart';

/// If the tutorial is started there, [openToday] shows it.
Future<void> openStrandSettings(
  BuildContext context, {
  required VoidCallback openToday,
}) async {
  final started = await strandPush<bool>(context, const StrandSettings());
  if (started ?? false) openToday();
}

class StrandSettings extends StatelessWidget {
  const StrandSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);

    void act(SettingAction action) {
      final screens = Navigator.of(context);
      switch (action) {
        case SettingAction.privacy:
          strandPush<void>(context, const StrandPrivacy());
        case SettingAction.tutorial:
          screens.pop(true);
          s.begin(s.teach());
        case SettingAction.licenses:
          strandPush<void>(
            context,
            const LicensePage(applicationName: 'yThread'),
          );
        case SettingAction.screens:
          screens.pushNamed('/review');
        case SettingAction.export || SettingAction.import:
        // Nothing is stored yet.
      }
    }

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
      const opens = EdgeInsets.fromLTRB(hang, 13, edge - 6, 13);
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
                    selectedForegroundColor: c.mark,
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
            padding: opens,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 16,
                    runSpacing: 2,
                    children: [
                      label,
                      Text(
                        languages.containsValue(value)
                            ? value
                            : context.tr(value),
                        style: strandType(17, color: c.quiet, height: 1.35),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const StrandOpens(line: 17.5 * 1.3),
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
                  StrandSwitch(value: value, onChanged: onChanged),
                ],
              ),
            ),
          ),
        ),
        ActionSetting() => InkWell(
          onTap: () => act(r.action),
          child: Padding(
            padding: opens,
            child: Row(
              children: [
                Expanded(child: label),
                const StrandOpens(line: 17.5 * 1.3),
              ],
            ),
          ),
        ),
      };
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings'))),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          for (final (title, rows) in [
            ...settingsFor(s),
            if (allScreens)
              (
                'Prototype',
                const [
                  ActionSetting(
                    SettingAction.screens,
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
                  style: strandType(16, weight: 640, color: c.mark),
                ),
              ),
            ),
            for (final r in rows) row(r),
          ],
        ],
      ),
    );
  }
}
