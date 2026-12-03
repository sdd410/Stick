import 'package:flutter/material.dart';

import '../../controller/stick_scope.dart';
import '../../theme.dart';

/// Opens the list of live habits; tapping one selects it.
Future<void> showHabitSwitcher(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const HabitSwitcherSheet(),
    );

/// Each live habit with its emoji, name and day, a ✓ when done today and
/// "Read-only" when Pro ended for it.
class HabitSwitcherSheet extends StatelessWidget {
  const HabitSwitcherSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final c = StickScope.of(context);
    final homes = c.homes;
    final live = [
      for (final h in c.habits)
        if (!h.archived && homes.containsKey(h.id)) h,
    ];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          for (final h in live)
            ListTile(
              key: ValueKey('habit-row-${h.id}'),
              selected: h.id == c.selectedHabitId,
              selectedColor: StickColors.lime,
              leading: ExcludeSemantics(
                child: Text(h.emoji, style: const TextStyle(fontSize: 24)),
              ),
              title: Text(h.name),
              subtitle: Text('Day ${homes[h.id]!.dayNumber}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (c.isReadOnly(h.id))
                    const Text(
                      'Read-only',
                      style: TextStyle(color: StickColors.muted),
                    ),
                  if (homes[h.id]!.checkedInToday) ...[
                    const SizedBox(width: 8),
                    const Text(
                      '✓',
                      style: TextStyle(color: StickColors.lime, fontSize: 18),
                    ),
                  ],
                ],
              ),
              onTap: () {
                Navigator.of(context).pop();
                c.selectHabit(h.id);
              },
            ),
        ],
      ),
    );
  }
}
