import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app.dart' show openPro;
import '../../controller/stick_scope.dart';
import '../../domain/progress.dart';
import '../../domain/tiers.dart';
import '../../theme.dart';
import '../pro/pro_chip.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({
    super.key,
    this.onOpenReplay,
    this.onOpenHistory,
    this.onBack,
  });

  /// The bottom button; defaults to closing the screen. As a tab it goes
  /// back to the Home tab.
  final VoidCallback? onBack;

  /// Opens the replay. The "Messages to future you" block shows only when
  /// there are clips and this is set.
  final VoidCallback? onOpenReplay;

  /// Opens the history grid (Pro). Free users get the Pro screen instead.
  final VoidCallback? onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final c = StickScope.of(context);
    final snap = c.snapshot;
    final home = c.home;
    if (snap == null || home == null) return const Scaffold();
    final p = computeProgress(snap, home);
    final textTheme = Theme.of(context).textTheme;
    final maxDays = p.bars.fold<int>(14, (m, b) => math.max(m, b.daysDone));
    final anyStar = p.bars.any((b) => b.beatQuitDay);

    Widget stat(String label, int value) => Row(
      children: [
        Expanded(child: Text(label, style: textTheme.bodyLarge)),
        Text(
          '$value',
          style: textTheme.headlineSmall?.copyWith(color: StickColors.lime),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          snap.habit.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text(
              '${p.daysShowedUp}',
              textAlign: TextAlign.center,
              style: textTheme.displayLarge?.copyWith(
                color: StickColors.lime,
                fontSize: 96,
              ),
            ),
            Text(
              'Days you showed up',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 32),
            Text('Your attempts', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final b in p.bars)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            b.isCurrent
                                ? 'Attempt ${b.number} · now'
                                : 'Attempt ${b.number}',
                            style: textTheme.bodyMedium?.copyWith(
                              color: b.isCurrent ? StickColors.lime : null,
                            ),
                          ),
                        ),
                        Text(
                          b.daysDone == 1 ? '1 day' : '${b.daysDone} days',
                          style: textTheme.bodyMedium,
                        ),
                        if (b.beatQuitDay)
                          Text(
                            ' ★',
                            style: textTheme.bodyMedium?.copyWith(
                              color: StickColors.lime,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LayoutBuilder(
                      builder: (_, box) => Stack(
                        children: [
                          // Faint full-width track: shows the 0-day bar and
                          // the scale.
                          Container(
                            height: 16,
                            width: box.maxWidth,
                            decoration: BoxDecoration(
                              color: StickColors.muted.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          Container(
                            height: 16,
                            width: box.maxWidth * b.daysDone / maxDays,
                            decoration: BoxDecoration(
                              color: b.isCurrent
                                  ? StickColors.lime
                                  : StickColors.muted,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (anyStar)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '★ = got past your quit day',
                  style: textTheme.bodySmall?.copyWith(
                    color: StickColors.muted,
                  ),
                ),
              ),
            const SizedBox(height: 24),
            stat('Tiny days', p.tinyDays),
            Text(
              'They count.',
              style: textTheme.bodySmall?.copyWith(color: StickColors.muted),
            ),
            if (p.clipCount > 0 && onOpenReplay != null) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: onOpenReplay,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Messages to future you',
                          style: textTheme.bodyLarge,
                        ),
                      ),
                      Text(
                        '${p.clipCount}',
                        style: textTheme.headlineSmall?.copyWith(
                          color: StickColors.lime,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            InkWell(
              onTap: () => canUse(Feature.history, c.entitlement)
                  ? onOpenHistory?.call()
                  : openPro(context, highlight: Feature.history),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Text('History', style: textTheme.bodyLarge),
                    if (!canUse(Feature.history, c.entitlement)) ...[
                      const SizedBox(width: 8),
                      const ProChip(),
                    ],
                    const Spacer(),
                    const Icon(Icons.chevron_right, color: StickColors.muted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
              ),
              child: Text(
                home.dayNumber > p.nextQuitTarget
                    ? 'Back to Day ${home.dayNumber}'
                    : 'Get past Day ${p.nextQuitTarget} this time',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
