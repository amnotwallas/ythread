import 'package:flutter/material.dart';

import '../../prototype/strings.dart';
import 'strand_snail_path.dart';
import 'strand_style.dart';

/// What happens to what someone writes. The thread ends in the shell: nothing
/// goes on from there.
class StrandPrivacy extends StatelessWidget {
  const StrandPrivacy({super.key});

  static const _facts = [
    (
      'yThread does not use the internet',
      'No accounts, no ads, no statistics.',
    ),
    ('It is left out of your phone’s backups', 'A new phone starts empty.'),
    ('Deleting the app deletes everything', null),
  ];

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Privacy'))),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          const SizedBox(
            height: SnailPath.minHeight,
            child: SnailPath(
              awake: false,
              progress: 1,
              step: null,
              more: false,
              goesOn: false,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(hang, 0, edge, 12),
            child: Semantics(
              header: true,
              child: Text(
                context.tr('What you write stays on your phone'),
                style: strandType(32, weight: 660, height: 1.2, spacing: -.2),
              ),
            ),
          ),
          for (final (fact, more) in _facts)
            Padding(
              padding: const EdgeInsets.fromLTRB(hang, 13, edge, 13),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(fact),
                      style: strandType(17.5, weight: 600, height: 1.3),
                    ),
                    if (more != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        context.tr(more),
                        style: strandType(16, color: c.quiet),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
