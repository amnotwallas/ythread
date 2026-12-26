import 'package:flutter/material.dart';

import 'block_flow.dart';
import 'block_settings.dart';
import 'block_shell.dart';
import 'block_widget.dart';

export 'block_style.dart' show BlockTheme;

Widget blockScreen(String name) => switch (name) {
  'agenda' => const BlockShell(tab: 1),
  'inbox' => const BlockShell(tab: 2),
  'focus' => const BlockShell(focus: true),
  'capture' => const BlockShell(focus: true, open: BlockOpen.capture),
  'unstuck' => const BlockShell(focus: true, open: BlockOpen.unstuck),
  'resume' => const BlockResume(),
  'overwhelmed' => const BlockOverwhelmed(),
  'settings' => const BlockSettings(),
  'widget' => const BlockWidgetPreview(),
  _ => const BlockShell(),
};
