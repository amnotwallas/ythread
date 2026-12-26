import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Tells screen-reader users a thought was saved and what they return to.
void announceKept(BuildContext context, String step) =>
    SemanticsService.sendAnnouncement(
      View.of(context),
      'Kept. Back to: $step',
      Directionality.of(context),
    );
