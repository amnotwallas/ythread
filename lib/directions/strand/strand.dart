import 'package:flutter/material.dart';

import 'strand_flow.dart';
import 'strand_shell.dart';
import 'strand_settings.dart';
import 'strand_widget.dart';

export 'strand_style.dart' show StrandTheme;

Widget strandScreen(String name) => switch (name) {
  'agenda' => const StrandShell(tab: 1),
  'inbox' => const StrandShell(tab: 2),
  'focus' => const StrandFocus(),
  'capture' => const StrandFocus(open: StrandOpen.capture),
  'unstuck' => const StrandFocus(open: StrandOpen.unstuck),
  'resume' => const StrandResume(),
  'overwhelmed' => const StrandOverwhelmed(),
  'settings' => const StrandSettings(),
  'widget' => const StrandWidgetPreview(),
  _ => const StrandShell(),
};
