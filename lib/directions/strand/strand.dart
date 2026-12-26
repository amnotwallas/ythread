import 'package:flutter/material.dart';

import 'strand_flow.dart';
import 'strand_shell.dart';
import 'strand_opening.dart';
import 'strand_settings.dart';
import 'strand_welcome.dart';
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
  'loading' => const StrandLoading(),
  'loading-again' => const StrandLoading.again(),
  'first-launch' => const StrandWelcome(),
  'onboarding' => const StrandWelcome(page: 0),
  'onboarding-2' => const StrandWelcome(page: 1),
  'onboarding-3' => const StrandWelcome(page: 2),
  'first-step' => const StrandWelcome(page: 2, firstStep: true),
  'widget' => const StrandWidgetPreview(),
  _ => const StrandShell(),
};
