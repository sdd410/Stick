import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app.dart' show openPro;
import '../../controller/stick_scope.dart';
import '../../domain/day_clock.dart';
import '../../domain/heat_map.dart';
import '../../domain/tiers.dart';
import '../../theme.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

String _month(DayKey d) => _months[int.parse(d.split('-')[1]) - 1];

String _shortDate(DayKey d) => '${int.parse(d.split('-')[2])} ${_month(d)}';

String _plural(int n, String one, String many) => n == 1 ? one : many;

/// The history grid (Pro), like GitHub's contribution graph: the last 16
/// weeks in big squares by default, or a whole calendar year.
class HeatMapScreen extends StatefulWidget {
  const HeatMapScreen({super.key, this.habitId});

  /// The habit to open on; null = the selected one.
  final int? habitId;

  @override
  State<HeatMapScreen> createState() => _HeatMapScreenState();
}

class _HeatMapScreenState extends State<HeatMapScreen> {
  /// The habit shown; null = the selected one.
  late int? _habitId = widget.habitId;

  /// Shows archived habits in the picker instead of live ones.
  bool _archived = false;

  /// The year shown; null = the last 16 weeks.
  int? _year;

  void _pick({int? habitId, bool? archived}) => setState(() {
    _habitId = habitId;
    if (archived != null) _archived = archived;
  });

  void _show(HeatCell c, DayKey today) {
    final text = switch (c.kind) {
      CellKind.showedUp => 'Showed up',
      CellKind.tiny => 'Tiny version',
      CellKind.missed => 'Missed',
      CellKind.today => 'Today',
      CellKind.beforeStart || CellKind.future => null,
    };
    if (text == null) return;
    final year = c.day.substring(0, 4);
    final date = year == today.substring(0, 4)
        ? _shortDate(c.day)
        : '${_shortDate(c.day)} $year';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$date · $text')));
  }

  @override
  Widget build(BuildContext context) {
    final c = StickScope.of(context);
    // Checked here too, not only where History is opened: Pro can end while
    // this page is open (a refund found on resume), and the page must lock.
    if (!canUse(Feature.history, c.entitlement)) return const _Locked();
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
    final today = c.today;
    final years = historyYears(snap, today);
    final year = years.contains(_year) ? _year : null;
    final grid = year == null
        ? recentGrid(snap, today)
        : yearGrid(snap, today, year);
    final stats = heatStats(snap, today);
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: StickColors.muted);

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
              const SizedBox(height: 12),
            ] else ...[
              Text(
                '${snap.habit.emoji} ${snap.habit.name}',
                style: textTheme.titleSmall?.copyWith(
                  color: StickColors.chipText,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  key: const ValueKey('range-recent'),
                  label: const Text('Last 16 weeks'),
                  selected: year == null,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _year = null),
                ),
                for (final y in years)
                  ChoiceChip(
                    key: ValueKey('range-$y'),
                    label: Text('$y'),
                    selected: year == y,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _year = y),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${stats.checkIns} '
              '${_plural(stats.checkIns, 'check-in', 'check-ins')}',
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 2),
            Text(
              'best run ${stats.bestRun} '
              '${_plural(stats.bestRun, 'day', 'days')} · '
              'started ${_shortDate(stats.startDay)}',
              style: textTheme.bodyMedium?.copyWith(color: StickColors.muted),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: StickColors.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: LayoutBuilder(
                builder: (_, box) => _Grid(
                  grid: grid,
                  width: box.maxWidth,
                  big: year == null,
                  labelStyle: muted,
                  onTap: (cell) => _show(cell, today),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _Legend(style: muted),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    value: '${stats.currentRun}',
                    label: 'current run',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Stat(
                    value: stats.percentSinceStart == null
                        ? '–'
                        : '${stats.percentSinceStart}%',
                    label: 'since you started',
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

/// The weeks as columns, sized to fill [width] with no scrolling.
class _Grid extends StatelessWidget {
  const _Grid({
    required this.grid,
    required this.width,
    required this.big,
    required this.labelStyle,
    required this.onTap,
  });

  final HeatGrid grid;
  final double width;

  /// Big squares with weekday letters (16 weeks) or small ones (a year).
  final bool big;
  final TextStyle? labelStyle;
  final void Function(HeatCell) onTap;

  static const _lettersWidth = 16.0;
  static const _monthsHeight = 16.0;

  @override
  Widget build(BuildContext context) {
    final weeks = grid.weeks;
    final gap = big ? 3.0 : 1.5;
    // A fresh start's divider goes before the column it began in (never
    // before the first one).
    final divided = <int>{
      for (var i = 1; i < weeks.length; i++)
        if (weeks[i].any(
          (c) => c != null && grid.attemptStarts.contains(c.day),
        ))
          i,
    };
    final dividerWidth = 1 + gap;
    final available =
        width - (big ? _lettersWidth : 0) - divided.length * dividerWidth;
    final step = math.min(big ? 30.0 : 12.0, available / weeks.length);
    final cell = step - gap;
    final radius = big ? 3.0 : 1.0;

    // Column x positions, for the month labels.
    final xs = <double>[];
    var x = 0.0;
    for (var i = 0; i < weeks.length; i++) {
      if (divided.contains(i)) x += dividerWidth;
      xs.add(x);
      x += step;
    }

    final labels = <Widget>[];
    var lastLabelX = double.negativeInfinity;
    for (var i = 0; i < weeks.length; i++) {
      final days = weeks[i].whereType<HeatCell>();
      final first = days.where((d) => d.day.endsWith('-01')).firstOrNull;
      final label = first ?? (i == 0 && big ? days.firstOrNull : null);
      if (label == null || xs[i] - lastLabelX < 24) continue;
      lastLabelX = xs[i];
      labels.add(
        Positioned(
          left: xs[i],
          top: 0,
          child: Text(_month(label.day), style: labelStyle),
        ),
      );
    }

    final columns = <Widget>[
      for (var i = 0; i < weeks.length; i++) ...[
        if (divided.contains(i))
          Container(
            key: const ValueKey('attempt-divider'),
            width: 1,
            height: 7 * step - gap,
            margin: EdgeInsets.only(right: gap),
            color: StickColors.muted,
          ),
        Padding(
          padding: EdgeInsets.only(right: gap),
          child: Column(
            children: [
              for (var r = 0; r < 7; r++)
                Padding(
                  padding: EdgeInsets.only(bottom: r == 6 ? 0 : gap),
                  child: _Cell(
                    weeks[i][r],
                    size: cell,
                    radius: radius,
                    onTap: onTap,
                  ),
                ),
            ],
          ),
        ),
      ],
    ];

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _monthsHeight,
          width: x,
          child: Stack(clipBehavior: Clip.none, children: labels),
        ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: columns),
      ],
    );
    if (!big) return body;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _lettersWidth,
          child: Column(
            key: const ValueKey('weekday-letters'),
            children: [
              const SizedBox(height: _monthsHeight),
              for (final l in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                SizedBox(
                  height: step,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      height: cell,
                      child: Center(child: Text(l, style: labelStyle)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        body,
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(
    this.cell, {
    required this.size,
    required this.radius,
    required this.onTap,
  });

  final HeatCell? cell;
  final double size;
  final double radius;
  final void Function(HeatCell) onTap;

  @override
  Widget build(BuildContext context) {
    final c = cell;
    if (c == null) return SizedBox(width: size, height: size);
    final Color? fill = switch (c.kind) {
      CellKind.showedUp => StickColors.lime,
      CellKind.tiny => StickColors.tiny,
      CellKind.missed => StickColors.missed,
      CellKind.beforeStart => StickColors.notStarted,
      CellKind.future => StickColors.future,
      CellKind.today => null,
    };
    return GestureDetector(
      key: ValueKey('cell-${c.day}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(c),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radius),
          border: c.kind == CellKind.today
              ? Border.all(color: StickColors.lime, width: 1.5)
              : null,
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.style});

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    Widget swatch(Color c) => Container(
      width: 10,
      height: 10,
      margin: const EdgeInsets.only(left: 5, right: 10),
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text('Missed', style: style),
        swatch(StickColors.missed),
        Text('Tiny', style: style),
        swatch(StickColors.tiny),
        Text('Showed up', style: style),
        swatch(StickColors.lime),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: StickColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(color: StickColors.lime),
          ),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(color: StickColors.muted),
          ),
        ],
      ),
    );
  }
}

/// History without Pro: what it is, and the way to Pro. Never the grid.
class _Locked extends StatelessWidget {
  const _Locked();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('History')),
    body: SafeArea(
      child: Padding(
        key: const Key('history-locked'),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'History is part of Stick Pro.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'See every day you showed up, week by week and year by year.',
              textAlign: TextAlign.center,
              style: TextStyle(color: StickColors.muted),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => openPro(context, highlight: Feature.history),
              child: const Text('See Stick Pro'),
            ),
          ],
        ),
      ),
    ),
  );
}
