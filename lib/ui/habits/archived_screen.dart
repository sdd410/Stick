import 'package:flutter/material.dart';

import '../../app.dart' show openPro;
import '../../controller/stick_scope.dart';
import '../../domain/tiers.dart';
import '../../theme.dart';

/// Archived habits, each with Restore. Restoring makes a second live habit,
/// so it needs Pro; without it, Restore opens the Pro screen.
class ArchivedScreen extends StatefulWidget {
  const ArchivedScreen({super.key});

  @override
  State<ArchivedScreen> createState() => _ArchivedScreenState();
}

class _ArchivedScreenState extends State<ArchivedScreen> {
  bool _busy = false;

  Future<void> _restore(int id) async {
    final c = StickScope.of(context);
    final live = c.habits.where((h) => !h.archived).length;
    if (live > 0 && !canUse(Feature.multipleHabits, c.entitlement)) {
      await openPro(context, highlight: Feature.multipleHabits);
      return;
    }
    if (_busy) return;
    _busy = true;
    try {
      await c.setArchived(id, false);
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = StickScope.of(context);
    final archived = [
      for (final h in c.habits)
        if (h.archived) h,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Archived habits')),
      body: archived.isEmpty
          ? const Center(
              child: Text(
                'No archived habits.',
                style: TextStyle(color: StickColors.muted),
              ),
            )
          : ListView(
              children: [
                for (final h in archived)
                  ListTile(
                    leading: ExcludeSemantics(
                      child: Text(
                        h.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                    title: Text(h.name),
                    trailing: TextButton(
                      onPressed: () => _restore(h.id),
                      child: const Text('Restore'),
                    ),
                  ),
              ],
            ),
    );
  }
}
