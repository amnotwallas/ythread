import 'package:flutter/material.dart';

import 'sample_state.dart';
import 'strings.dart';

/// Shared settings content, so both directions are compared on form alone.
sealed class SettingRow {
  const SettingRow(this.title, [this.detail]);
  final String title;
  final String? detail;
}

class ValueSetting extends SettingRow {
  const ValueSetting(super.title, this.value, [super.detail]);
  final String value;
}

/// Opens the language choice in Strand.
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

class ActionSetting extends SettingRow {
  const ActionSetting(super.title, [super.detail]);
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
        'Export a copy',
        'A JSON file, saved where you choose.',
      ),
      const ActionSetting('Import a copy'),
    ],
  ),
];

const themeLabels = {
  ThemeMode.system: 'System',
  ThemeMode.light: 'Light',
  ThemeMode.dark: 'Dark',
};
