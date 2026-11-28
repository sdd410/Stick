import 'package:flutter/material.dart';

import '../../controller/stick_scope.dart';
import '../../theme.dart';

/// Archived habits, each with Restore. Without Pro a restored habit comes
/// back read-only; "Use this habit for free" on Home swaps which one is
/// usable.
class ArchivedScreen extends StatefulWidget {
  const ArchivedScreen({super.key});

  @override
  State<ArchivedScreen> createState() => _ArchivedScreenState();
}

class _ArchivedScreenState extends State<ArchivedScreen> {
  bool _busy = false;

  Future<void> _restore(int id) async {
    final c = StickScope.of(context);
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
