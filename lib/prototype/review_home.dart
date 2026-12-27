import 'package:flutter/material.dart';

/// Debug flag: adds the list of all screens to Settings and opens `/review`.
/// Off unless the app is run or built with `--dart-define=ALL_SCREENS=true`.
const allScreens = bool.fromEnvironment('ALL_SCREENS');

/// Entry point for hands-on review. Not part of the product.
class ReviewHome extends StatelessWidget {
  const ReviewHome({super.key});

  static const screens = [
    ('first-launch', 'First launch'),
    ('loading', 'Loading'),
    ('onboarding', 'Onboarding'),
    ('first-step', 'First step'),
    ('today', 'Today'),
    ('capture', 'Write something down'),
    ('unstuck', 'Get unstuck'),
    ('overwhelmed', 'Overwhelmed'),
    ('agenda', 'Agenda'),
    ('task', 'Task'),
    ('reminders', 'Reminders'),
    ('settings', 'Settings'),
    ('privacy', 'Privacy'),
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
