import '../data/repository.dart';
import 'day_clock.dart';

enum CellKind { showedUp, missed, beforeStart, today, todayDone }

class HeatCell {
  const HeatCell(this.day, this.kind);

  final DayKey day;
  final CellKind kind;
}

class HeatMap {
  const HeatMap({
    required this.weeks,
    required this.checkIns,
    required this.bestRun,
    required this.attemptStarts,
  });

  /// Columns, Monday to Sunday. A null cell is a day in the future.
  final List<List<HeatCell?>> weeks;

  /// Distinct days with a check-in, across every attempt.
  final int checkIns;

  /// The longest run of consecutive showed-up days (today counts when done).
  final int bestRun;

  /// The start day of attempts 2 and up (a fresh start).
  final Set<DayKey> attemptStarts;
}

/// The history grid for one habit: every day from the first attempt's start
/// to [today], with a missed day just a day without a check-in.
HeatMap computeHeatMap(Snapshot s, DayKey today) {
  final attempts = [...s.ended, s.current]
    ..sort((a, b) => a.number.compareTo(b.number));
  final first = attempts
      .map((a) => a.startDay)
      .reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
  final done = {for (final c in s.allCheckIns) c.day};
  final start = first.compareTo(today) > 0 ? today : first;

  // DateTime.weekday: Monday is 1.
  final startWeekday = _weekday(start);
  final gridStart = addDays(start, -(startWeekday - 1));

  final weeks = <List<HeatCell?>>[];
  var run = 0;
  var best = 0;
  var day = gridStart;
  while (day.compareTo(today) <= 0) {
    final column = <HeatCell?>[];
    for (var i = 0; i < 7; i++) {
      final d = addDays(day, i);
      if (d.compareTo(today) > 0) {
        column.add(null);
        continue;
      }
      final CellKind kind;
      if (d.compareTo(start) < 0) {
        kind = CellKind.beforeStart;
      } else if (d == today) {
        kind = done.contains(d) ? CellKind.todayDone : CellKind.today;
      } else {
        kind = done.contains(d) ? CellKind.showedUp : CellKind.missed;
      }
      if (kind == CellKind.showedUp || kind == CellKind.todayDone) {
        run++;
        if (run > best) best = run;
      } else if (kind != CellKind.today) {
        run = 0;
      }
      column.add(HeatCell(d, kind));
    }
    weeks.add(column);
    day = addDays(day, 7);
  }

  return HeatMap(
    weeks: weeks,
    checkIns: done.length,
    bestRun: best,
    attemptStarts: {
      for (final a in attempts)
        if (a.number >= 2) a.startDay,
    },
  );
}

int _weekday(DayKey d) {
  final p = d.split('-');
  return DateTime.utc(
    int.parse(p[0]),
    int.parse(p[1]),
    int.parse(p[2]),
  ).weekday;
}
