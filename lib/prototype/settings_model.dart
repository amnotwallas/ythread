import 'package:flutter/material.dart';

import 'sample_state.dart';
import 'strings.dart';

/// What Settings contains, apart from how it is drawn.
sealed class SettingRow {
  const SettingRow(this.title, [this.detail]);
  final String title;
  final String? detail;
}

class ValueSetting extends SettingRow {
  const ValueSetting(super.title, this.value, [super.detail]);
  final String value;
}

/// Opens the language choice.
class LanguageSetting extends ValueSetting {
  const LanguageSetting(super.title, super.value);
}

class SwitchSetting extends SettingRow {
  const SwitchSetting(super.title, this.value, this.onChanged, [super.detail]);
  final bool value;
  final ValueChanged<bool> onChanged;
}

class ThemeSetting extends SettingRow {
  const ThemeSetting(super.title);
}

enum SettingAction { privacy, export, import, tutorial, licenses, screens }

class ActionSetting extends SettingRow {
  const ActionSetting(this.action, super.title, [super.detail]);
  final SettingAction action;
}

List<(String, List<SettingRow>)> settingsFor(SampleState s) => [
  (
    'Look',
    [
      const ThemeSetting('Appearance'),
      LanguageSetting(
        'Language',
        languages[s.locale?.languageCode] ?? 'Same as device',
      ),
    ],
  ),
  (
    'Reminders',
    [
      SwitchSetting(
        'Remind me to pick things up',
        s.reminders,
        (v) => s.update(() => s.reminders = v),
      ),
      const ValueSetting('How often', 'Twice a day at most'),
      const ValueSetting('Quiet hours', '22:00 to 08:00'),
    ],
  ),
  (
    'Privacy',
    [
      const ActionSetting(
        SettingAction.privacy,
        'What you write stays on your phone',
      ),
      SwitchSetting(
        'Show step in notifications',
        s.stepOnLockScreen,
        (v) => s.update(() => s.stepOnLockScreen = v),
        'When off, reminders only say that a task is waiting.',
      ),
      SwitchSetting(
        'Show step on the widget',
        s.stepOnWidget,
        (v) => s.update(() => s.stepOnWidget = v),
      ),
    ],
  ),
  (
    'Your data',
    [
      const ActionSetting(
        SettingAction.export,
        'Export a copy',
        'A JSON file, saved where you choose.',
      ),
      const ActionSetting(SettingAction.import, 'Import a copy'),
    ],
  ),
  (
    'About yThread',
    [
      const ActionSetting(SettingAction.tutorial, 'Start the tutorial'),
      const ActionSetting(SettingAction.licenses, 'Licenses'),
    ],
  ),
];

const themeLabels = {
  ThemeMode.system: 'System',
  ThemeMode.light: 'Light',
  ThemeMode.dark: 'Dark',
};
