import 'package:flutter/material.dart';

/// Debug flag: adds the list of all screens to Settings and opens `/review`.
/// Off unless the app is run or built with `--dart-define=ALL_SCREENS=true`.
const allScreens = bool.fromEnvironment('ALL_SCREENS');

/// Entry point for hands-on review. Not part of the product.
class ReviewHome extends StatelessWidget {
  const ReviewHome({super.key});

  static const screens = [
    ('first-launch', 'First launch'),
    ('loading', 'Loading, first time'),
    ('loading-again', 'Loading, after that'),
    ('onboarding', 'Onboarding'),
    ('first-step', 'First step'),
    ('today', 'Today'),
    ('focus', 'Focus'),
    ('capture', 'Quick capture'),
    ('unstuck', 'Get unstuck'),
    ('resume', 'Resume'),
    ('overwhelmed', 'Overwhelmed'),
    ('agenda', 'Agenda'),
    ('inbox', 'Inbox'),
    ('settings', 'Settings'),
    ('widget', 'Home-screen widget'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('All screens')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Wrap(
          spacing: 8,
          children: [
            for (final (route, label) in screens)
              ActionChip(
                label: Text(label),
                onPressed: () => Navigator.of(context).pushNamed('/$route'),
              ),
          ],
        ),
      ),
    ),
  );
}
