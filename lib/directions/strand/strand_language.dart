import 'package:flutter/material.dart';

import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_flow.dart';
import 'strand_style.dart';

/// Shows the language in use and opens the choice.
class StrandLanguageButton extends StatelessWidget {
  const StrandLanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final now = languages[Localizations.localeOf(context).languageCode]!;
    return Semantics(
      button: true,
      label: context.tr('Language: {0}', [now]),
      excludeSemantics: true,
      onTap: () => showStrandLanguage(context),
      child: TextButton.icon(
        onPressed: () => showStrandLanguage(context),
        style: TextButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: strandType(16.5, weight: 560, height: 1.25),
        ),
        icon: Icon(PIcon.language(context), size: 21, color: c.thread),
        label: Text(now),
      ),
    );
  }
}

Future<void> showStrandLanguage(BuildContext context) =>
    strandSheet<void>(context, const _LanguageSheet());

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        top: 22,
        bottom: MediaQuery.viewPaddingOf(context).bottom + 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 8),
            child: Semantics(
              header: true,
              child: Text(
                context.tr('Language'),
                style: strandType(24, weight: 640, height: 1.25),
              ),
            ),
          ),
          for (final code in [null, ...languages.keys])
            MergeSemantics(
              child: Semantics(
                button: true,
                selected: s.locale?.languageCode == code,
                child: InkWell(
                  onTap: () {
                    s.update(
                      () => s.locale = code == null ? null : Locale(code),
                    );
                    Navigator.of(context).pop();
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 15, 24, 15),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            languages[code] ?? context.tr('Same as device'),
                            style: strandType(18.5, weight: 520, height: 1.3),
                          ),
                        ),
                        SizedBox.square(
                          dimension: 24,
                          child: s.locale?.languageCode == code
                              ? Icon(
                                  PIcon.check(context),
                                  size: 24,
                                  color: c.thread,
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
