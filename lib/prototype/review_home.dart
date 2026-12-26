import 'package:flutter/material.dart';

import 'y_mark.dart';

/// Entry point for hands-on review. Not part of the product.
class ReviewHome extends StatelessWidget {
  const ReviewHome({super.key});

  static const screens = [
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

  /// Drawn for the chosen direction only.
  static const strandOnly = [
    ('first-launch', 'First launch'),
    ('loading', 'Loading, first time'),
    ('loading-again', 'Loading, after that'),
    ('onboarding', 'Onboarding'),
    ('first-step', 'First step'),
  ];

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    Widget direction(String id, String name, String idea) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(idea, style: const TextStyle(fontSize: 16, height: 1.4)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final (route, label) in [
              if (id == 'a') ...strandOnly,
              ...screens,
            ])
              ActionChip(
                label: Text(label),
                onPressed: () => Navigator.of(context).pushNamed('/$id/$route'),
              ),
          ],
        ),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: YMark(size: 48, color: ink),
            ),
            const SizedBox(height: 16),
            const Text(
              'Design review',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 28),
            direction(
              'a',
              'A. Strand',
              'One line runs through every screen. Your step sits on it, thoughts branch off it.',
            ),
            const SizedBox(height: 32),
            direction(
              'b',
              'B. Block',
              'Your task is one solid object, always in reach. It grows when you focus.',
            ),
          ],
        ),
      ),
    );
  }
}
