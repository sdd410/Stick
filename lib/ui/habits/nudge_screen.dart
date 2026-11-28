import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../theme.dart';

/// The goal-hopping pause before adding a habit while another one is still
/// below day 14. Gentle: going back is the big button, adding stays one tap.
class NudgeScreen extends StatefulWidget {
  const NudgeScreen({
    super.key,
    required this.habit,
    required this.dayNumber,
    this.dayOneClip,
    this.onPlayClip,
    required this.onKeepGoing,
    required this.onAddAnyway,
  });

  final Habit habit;
  final int dayNumber;

  /// The habit's Day 1 message; it plays (once by itself, then on tap)
  /// instead of the written why when [onPlayClip] can play it.
  final Clip? dayOneClip;
  final Future<void> Function(Clip clip)? onPlayClip;
  final VoidCallback onKeepGoing;
  final VoidCallback onAddAnyway;

  @override
  State<NudgeScreen> createState() => _NudgeScreenState();
}

class _NudgeScreenState extends State<NudgeScreen> {
  Clip? get _clip => widget.onPlayClip == null ? null : widget.dayOneClip;

  @override
  void initState() {
    super.initState();
    final clip = _clip;
    if (clip != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onPlayClip!(clip);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final h = widget.habit;
    final why = h.why.trim();
    final clip = _clip;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              ExcludeSemantics(
                child: Text(
                  h.emoji,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 56),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "You're on day ${widget.dayNumber} of ${h.name}.",
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              if (clip != null) ...[
                Text(
                  'Day 1 you said:',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    color: StickColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: OutlinedButton(
                    onPressed: () => widget.onPlayClip!(clip),
                    child: const Text('▶ Play your Day 1 message'),
                  ),
                ),
              ] else if (why.isNotEmpty)
                Text(
                  'Day 1 you said: "$why"',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    color: StickColors.muted,
                  ),
                ),
              const Spacer(),
              FilledButton(
                onPressed: widget.onKeepGoing,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(60),
                ),
                child: Text(
                  'Keep going with ${h.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: widget.onAddAnyway,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Add anyway'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
