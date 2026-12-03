import 'package:flutter/material.dart';

import '../../controller/stick_scope.dart';
import '../../services/contact.dart';
import '../../theme.dart';

/// Once-per-attempt celebration after the check-in that gets past the
/// person's own wall (quit target + 1). Leaving it any way (button or back)
/// marks it seen, so it never shows twice for the same attempt.
class WallScreen extends StatelessWidget {
  const WallScreen({
    super.key,
    required this.quitTarget,
    required this.known,
    this.onInstagram,
  });

  /// The day this attempt was expected to end on.
  final int quitTarget;

  /// False when the wall is only the generic "day 3".
  final bool known;

  /// Opens the Instagram profile. Defaults to the real link opener.
  final VoidCallback? onInstagram;

  @override
  Widget build(BuildContext context) {
    final c = StickScope.of(context);
    final theme = Theme.of(context);
    final headline = known ? 'Day ${quitTarget + 1}.' : 'Day 4.';
    final middle = known
        ? 'Last time you stopped at day $quitTarget.'
        : 'Most people quit by day 3.';
    final last = known ? 'Not this time.' : 'Not you.';
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) c.markWallSeen();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Text(
                  headline,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.displayMedium?.copyWith(
                    color: StickColors.lime,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  middle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  last,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: StickColors.lime,
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(60),
                  ),
                  child: const Text('Keep going'),
                ),
                TextButton(
                  onPressed:
                      onInstagram ??
                      () => openExternalLink(Uri.parse(instagramUrl)),
                  child: const Text('Made it? Tell me on Instagram →'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
