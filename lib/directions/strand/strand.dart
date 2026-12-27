import 'package:flutter/material.dart';

import '../../prototype/sample_state.dart';
import 'strand_tangle.dart';
import 'strand_shell.dart';
import 'strand_opening.dart';
import 'strand_privacy.dart';
import 'strand_settings.dart';
import 'strand_task.dart';
import 'strand_welcome.dart';
import 'strand_widget.dart';

export 'strand_style.dart' show StrandTheme;

Widget strandScreen(String name) => switch (name) {
  'agenda' => const StrandShell(tab: 1),
  'reminders' => const StrandShell(tab: 2),
  'capture' => const StrandShell(open: StrandOpen.capture),
  'unstuck' => const StrandShell(open: StrandOpen.unstuck),
  'task' => Builder(
    builder: (context) => StrandTask(SampleScope.of(context).agenda[6]),
  ),
  'overwhelmed' => const StrandOverwhelmed(),
  'settings' => const StrandSettings(),
  'privacy' => const StrandPrivacy(),
  'loading' => const StrandLoading(),
  'first-launch' => const StrandWelcome(),
  'onboarding' => const StrandWelcome(page: 0),
  'onboarding-2' => const StrandWelcome(page: 1),
  'onboarding-3' => const StrandWelcome(page: 2),
  'first-step' => const StrandWelcome(page: 2, firstStep: true),
  'widget' => const StrandWidgetPreview(),
  _ => const StrandShell(),
};
