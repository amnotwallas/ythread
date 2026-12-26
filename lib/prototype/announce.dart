import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'strings.dart';

/// Tells screen-reader users a thought was saved and what they return to.
void announceKept(BuildContext context, String step) =>
    SemanticsService.sendAnnouncement(
      View.of(context),
      context.tr('Kept. Back to: {0}', [step]),
      Directionality.of(context),
    );
