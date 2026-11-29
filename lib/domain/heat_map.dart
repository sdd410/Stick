import '../data/repository.dart';
import 'day_clock.dart';

/// What one history square shows.
enum CellKind {
  /// A full check-in.
  showedUp,

  /// Only a tiny (rescue) check-in that day.
  tiny,

  /// A past day since the habit started with no check-in.
  missed,

  /// Before the habit started (a faint square).
  beforeStart,

  /// After today (a faint square).
  future,

  /// Today, not checked in yet (a lime outline).
  today,
}

class HeatCell {
  const HeatCell(this.day, this.kind, {this.isToday = false});

  final DayKey day;
  final CellKind kind;

  /// True for today's square, done or not.
  final bool isToday;
}

/// A grid of weeks (columns, Monday to Sunday). A null cell is a day outside
/// the window (a year view's days in the year before or after).
class HeatGrid {
  const HeatGrid({required this.weeks, required this.attemptStarts});

  final List<List<HeatCell?>> weeks;

  /// The start day of attempts 2 and up (a fresh start).
  final Set<DayKey> attemptStarts;
}

/// The numbers over and under the grid.
class HeatStats {
  const HeatStats({
    required this.checkIns,
    required this.bestRun,
    required this.currentRun,
    required this.percentSinceStart,
    required this.startDay,
  });

  /// Distinct days with a check-in (tiny ones too), across every attempt.
  final int checkIns;

  /// The longest run of consecutive check-in days (today counts when done).
  final int bestRun;

  /// The run ending today (if done) or yesterday. Today not done yet does
  /// not break it.
  final int currentRun;

  /// Check-in days over days since the start (today only once done),
  /// rounded; null on the first day before checking in.
  final int? percentSinceStart;

  /// The first attempt's start day.
  final DayKey startDay;
}

/// The default view: [weeks] full weeks ending with this week, so the grid
/// never looks empty however young the habit is.
HeatGrid recentGrid(Snapshot s, DayKey today, {int weeks = 16}) {
  final monday = _mondayOf(today);
  final first = addDays(monday, -(weeks - 1) * 7);
  return _grid(s, today, first, weeks, (_) => true);
}

/// Calendar year [year] in Monday-first weeks, GitHub style: days of the
/// years around it are blank.
HeatGrid yearGrid(Snapshot s, DayKey today, int year) {
  final jan1 = _key(DateTime.utc(year, 1, 1));
  final dec31 = _key(DateTime.utc(year, 12, 31));
  final first = _mondayOf(jan1);
  final weeks = _daysBetween(first, _mondayOf(dec31)) ~/ 7 + 1;
  return _grid(
    s,
    today,
    first,
    weeks,
    (d) => d.compareTo(jan1) >= 0 && d.compareTo(dec31) <= 0,
  );
}

/// Calendar years from the habit's start to today, newest first.
List<int> historyYears(Snapshot s, DayKey today) {
  final from = _year(_start(s, today));
  final to = _year(today);
  return [for (var y = to; y >= from; y--) y];
}

HeatStats heatStats(Snapshot s, DayKey today) {
  final start = _start(s, today);
  final done = {
    for (final c in s.allCheckIns)
      if (c.day.compareTo(start) >= 0 && c.day.compareTo(today) <= 0) c.day,
  };
  var run = 0;
  var best = 0;
  for (var d = start; d.compareTo(today) <= 0; d = addDays(d, 1)) {
    if (done.contains(d)) {
      run++;
      if (run > best) best = run;
    } else if (d != today) {
      run = 0;
    }
  }
  final todayDone = done.contains(today);
  final days = _daysBetween(start, today) + (todayDone ? 1 : 0);
  return HeatStats(
    checkIns: done.length,
    bestRun: best,
    currentRun: run,
    percentSinceStart: days == 0 ? null : (done.length * 100 / days).round(),
    startDay: start,
  );
}

HeatGrid _grid(
  Snapshot s,
  DayKey today,
  DayKey firstMonday,
  int weeks,
  bool Function(DayKey) inWindow,
) {
  final start = _start(s, today);
  final full = <DayKey>{};
  final tiny = <DayKey>{};
  for (final c in s.allCheckIns) {
    (c.tiny ? tiny : full).add(c.day);
  }
  final columns = <List<HeatCell?>>[];
  for (var w = 0; w < weeks; w++) {
    final column = <HeatCell?>[];
    for (var i = 0; i < 7; i++) {
      final d = addDays(firstMonday, w * 7 + i);
      if (!inWindow(d)) {
        column.add(null);
        continue;
      }
      final isToday = d == today;
      final CellKind kind;
      if (d.compareTo(today) > 0) {
        kind = CellKind.future;
      } else if (d.compareTo(start) < 0) {
        kind = CellKind.beforeStart;
      } else if (full.contains(d)) {
        kind = CellKind.showedUp;
      } else if (tiny.contains(d)) {
        kind = CellKind.tiny;
      } else {
        kind = isToday ? CellKind.today : CellKind.missed;
      }
      column.add(HeatCell(d, kind, isToday: isToday));
    }
    columns.add(column);
  }
  return HeatGrid(
    weeks: columns,
    attemptStarts: {
      for (final a in [...s.ended, s.current])
        if (a.number >= 2) a.startDay,
    },
  );
}

/// The first attempt's start day, never after [today].
DayKey _start(Snapshot s, DayKey today) {
  final first = [
    ...s.ended,
    s.current,
  ].map((a) => a.startDay).reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
  return first.compareTo(today) > 0 ? today : first;
}

DateTime _date(DayKey d) {
  final p = d.split('-');
  return DateTime.utc(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

DayKey _key(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

int _year(DayKey d) => int.parse(d.split('-')[0]);

int _daysBetween(DayKey a, DayKey b) => _date(b).difference(_date(a)).inDays;

/// DateTime.weekday: Monday is 1.
DayKey _mondayOf(DayKey d) => addDays(d, -(_date(d).weekday - 1));
