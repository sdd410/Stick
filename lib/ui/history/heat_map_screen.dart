import 'package:flutter/material.dart';

import '../../controller/stick_scope.dart';
import '../../domain/day_clock.dart';
import '../../domain/heat_map.dart';
import '../../theme.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

const double _cell = 18;
const double _gap = 3;

String _month(DayKey d) => _months[int.parse(d.split('-')[1]) - 1];

String _shortDate(DayKey d) => '${int.parse(d.split('-')[2])} ${_month(d)}';

/// The history grid (Pro): weeks as columns, Monday to Sunday as rows.
class HeatMapScreen extends StatefulWidget {
  const HeatMapScreen({super.key});

  @override
  State<HeatMapScreen> createState() => _HeatMapScreenState();
}

class _HeatMapScreenState extends State<HeatMapScreen> {
  final _scroll = ScrollController();
  bool _scrolled = false;

  /// The habit shown; null = the selected one.
  int? _habitId;

  /// Shows archived habits in the picker instead of live ones.
  bool _archived = false;

  void _pick({int? habitId, bool? archived}) => setState(() {
    _habitId = habitId;
    if (archived != null) _archived = archived;
    _scrolled = false; // open the new grid on today again
  });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show(HeatCell c) {
    final text = switch (c.kind) {
      CellKind.showedUp || CellKind.todayDone => 'Showed up',
      CellKind.missed => 'Missed',
      CellKind.today => 'Today',
      CellKind.beforeStart => null,
    };
    if (text == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${_shortDate(c.day)} · $text')));
  }

  @override
  Widget build(BuildContext context) {
    final c = StickScope.of(context);
    final known = [
      for (final h in c.habits)
        if (c.snapshotOf(h.id) != null) h,
    ];
    final live = [
      for (final h in known)
        if (!h.archived) h,
    ];
    final gone = [
      for (final h in known)
        if (h.archived) h,
    ];
    final archivedView = _archived && gone.isNotEmpty;
    final shown = archivedView ? gone : live;
    var id = _habitId ?? c.selectedHabitId;
    if (shown.isNotEmpty && !shown.any((h) => h.id == id)) {
      id = shown.first.id;
    }
    final snap = (id == null ? null : c.snapshotOf(id)) ?? c.snapshot;
    if (snap == null) return const Scaffold();
    final map = computeHeatMap(snap, c.today);
    final textTheme = Theme.of(context).textTheme;

    if (!_scrolled) {
      _scrolled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }

    final columns = <Widget>[];
    final labels = <Widget>[];
    String? lastMonth;
    for (final week in map.weeks) {
      final monday = week.first!.day;
      final month = _month(monday);
      final newMonth = month != lastMonth;
      lastMonth = month;
      final startsAttempt = week.any(
        (cell) => cell != null && map.attemptStarts.contains(cell.day),
      );
      final divider = startsAttempt
          ? Container(
              width: 1,
              height: 7 * (_cell + _gap),
              margin: const EdgeInsets.only(right: _gap),
              color: StickColors.muted,
            )
          : null;
      labels.add(
        SizedBox(
          width: _cell + _gap + (divider == null ? 0 : 1 + _gap),
          height: 20,
          child: newMonth
              ? OverflowBox(
                  alignment: Alignment.centerLeft,
                  maxWidth: 40,
                  child: Text(
                    month,
                    style: textTheme.bodySmall?.copyWith(
                      color: StickColors.muted,
                    ),
                  ),
                )
              : null,
        ),
      );
      columns.add(
        Row(
          children: [
            ?divider,
            Padding(
              padding: const EdgeInsets.only(right: _gap),
              child: Column(
                children: [
                  for (final cell in week)
                    Padding(
                      padding: const EdgeInsets.only(bottom: _gap),
                      child: _Cell(cell, onTap: _show),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            if (known.length > 1) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final h in shown)
                    ChoiceChip(
                      key: ValueKey('history-habit-${h.id}'),
                      label: Text('${h.emoji} ${h.name}'),
                      selected: h.id == snap.habit.id,
                      onSelected: (_) => _pick(habitId: h.id),
                    ),
                  if (gone.isNotEmpty)
                    FilterChip(
                      label: const Text('Archived'),
                      selected: archivedView,
                      onSelected: (v) => _pick(archived: v),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            Text(
              '${snap.habit.emoji} ${snap.habit.name} · ${map.checkIns} '
              'check-ins · best run ${map.bestRun} days',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  key: const ValueKey('weekday-letters'),
                  children: [
                    const SizedBox(height: 20, width: 20),
                    for (final l in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                      SizedBox(
                        width: 20,
                        height: _cell + _gap,
                        child: Text(
                          l,
                          style: textTheme.bodySmall?.copyWith(
                            color: StickColors.muted,
                          ),
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: labels),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: columns,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.cell, {required this.onTap});

  final HeatCell? cell;
  final void Function(HeatCell) onTap;

  @override
  Widget build(BuildContext context) {
    final c = cell;
    if (c == null) return const SizedBox(width: _cell, height: _cell);
    final (Color? fill, Color? border) = switch (c.kind) {
      CellKind.showedUp || CellKind.todayDone => (StickColors.lime, null),
      CellKind.missed => (StickColors.missed, null),
      CellKind.beforeStart => (null, StickColors.missed),
      CellKind.today => (null, StickColors.lime),
    };
    return GestureDetector(
      key: ValueKey('cell-${c.day}'),
      onTap: () => onTap(c),
      child: Container(
        width: _cell,
        height: _cell,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(4),
          border: border == null ? null : Border.all(color: border),
        ),
      ),
    );
  }
}
