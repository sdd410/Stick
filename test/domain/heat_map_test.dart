import 'package:flutter_test/flutter_test.dart';
import 'package:stick/data/repository.dart';
import 'package:stick/domain/day_clock.dart';
import 'package:stick/domain/heat_map.dart';
import 'package:stick/domain/models.dart';

Snapshot snap({
  required List<Attempt> attempts,
  required List<String> days,
  List<String> otherAttemptDays = const [],
  List<String> tinyDays = const [],
}) {
  final cur = attempts.last;
  return Snapshot(
    habit: Habit(
      id: 1,
      name: 'Walk',
      tiny: null,
      why: 'x',
      reminderMinutes: 1140,
      createdAt: DateTime(2026, 11, 1),
    ),
    current: cur,
    ended: attempts.sublist(0, attempts.length - 1),
    allCheckIns: [
      for (final d in days) CheckIn(day: d, attempt: 1, tiny: false),
      for (final d in otherAttemptDays)
        CheckIn(day: d, attempt: cur.number, tiny: false),
      for (final d in tinyDays)
        CheckIn(day: d, attempt: cur.number, tiny: true),
    ],
    clips: const [],
    flags: const Flags(homeStyle: HomeStyle.bigNumber),
  );
}

Attempt att(int n, String start) =>
    Attempt(number: n, startDay: start, quitTarget: 3);

HeatCell? cell(HeatGrid g, String day) {
  for (final w in g.weeks) {
    for (final c in w) {
      if (c?.day == day) return c;
    }
  }
  return null;
}

int cellCount(HeatGrid g) => g.weeks.fold(0, (n, w) => n + w.length);

void main() {
  // 2026-11-28 is a Saturday; 2026-11-23 is the Monday of that week.
  const today = '2026-11-28';

  group('last 16 weeks', () {
    test('always 16 full weeks (112 cells) ending this week, however young '
        'the habit', () {
      for (final start in ['2026-11-28', '2026-11-25', '2024-01-10']) {
        final g = recentGrid(
          snap(attempts: [att(1, start)], days: const []),
          today,
        );
        expect(g.weeks, hasLength(16));
        expect(g.weeks.every((w) => w.length == 7), isTrue);
        expect(cellCount(g), 112);
        expect(g.weeks.expand((w) => w).every((c) => c != null), isTrue);
        expect(g.weeks.last.first!.day, '2026-11-23');
        expect(g.weeks.first.first!.day, addDays('2026-11-23', -15 * 7));
      }
    });

    test('before the start is beforeStart, after today is future, a day with '
        'no check-in since the start is missed', () {
      final g = recentGrid(
        snap(
          attempts: [att(1, '2026-11-25')],
          days: ['2026-11-25', '2026-11-27'],
        ),
        today,
      );
      expect(cell(g, '2026-08-10')!.kind, CellKind.beforeStart);
      expect(cell(g, '2026-11-24')!.kind, CellKind.beforeStart);
      expect(cell(g, '2026-11-25')!.kind, CellKind.showedUp);
      expect(cell(g, '2026-11-26')!.kind, CellKind.missed);
      expect(cell(g, '2026-11-27')!.kind, CellKind.showedUp);
      expect(cell(g, '2026-11-28')!.kind, CellKind.today);
      expect(cell(g, '2026-11-28')!.isToday, isTrue);
      expect(cell(g, '2026-11-29')!.kind, CellKind.future);
    });

    test('a tiny check-in is tiny; a full one the same day wins', () {
      final g = recentGrid(
        snap(
          attempts: [att(1, '2026-11-20')],
          days: ['2026-11-21'],
          tinyDays: ['2026-11-21', '2026-11-22', '2026-11-28'],
        ),
        today,
      );
      expect(cell(g, '2026-11-21')!.kind, CellKind.showedUp);
      expect(cell(g, '2026-11-22')!.kind, CellKind.tiny);
      // Today done (tiny) is no longer the "today" outline.
      expect(cell(g, '2026-11-28')!.kind, CellKind.tiny);
      expect(cell(g, '2026-11-28')!.isToday, isTrue);
    });

    test('check-ins from ended attempts count, and fresh starts are kept', () {
      final g = recentGrid(
        snap(
          attempts: [att(1, '2026-11-23'), att(2, '2026-11-26')],
          days: ['2026-11-23', '2026-11-24'],
          otherAttemptDays: ['2026-11-26'],
        ),
        '2026-11-27',
      );
      expect(cell(g, '2026-11-23')!.kind, CellKind.showedUp);
      expect(cell(g, '2026-11-25')!.kind, CellKind.missed);
      expect(cell(g, '2026-11-26')!.kind, CellKind.showedUp);
      expect(g.attemptStarts, {'2026-11-26'});
    });

    test('today before 3 am is still yesterday', () {
      final t = dayKeyOf(DateTime(2026, 11, 29, 2, 30));
      expect(t, '2026-11-28');
      final g = recentGrid(
        snap(attempts: [att(1, '2026-11-26')], days: ['2026-11-26']),
        t,
      );
      expect(cell(g, '2026-11-28')!.kind, CellKind.today);
      expect(cell(g, '2026-11-29')!.kind, CellKind.future);
    });
  });

  group('a year', () {
    test('Monday-first weeks covering the whole year; days outside it are '
        'blank', () {
      final g = yearGrid(
        snap(attempts: [att(1, '2026-11-25')], days: ['2026-11-25']),
        today,
        2026,
      );
      // 1 Jan 2026 is a Thursday: the first column starts Mon 29 Dec 2025.
      expect(g.weeks.first.first, isNull);
      expect(g.weeks.first[3]!.day, '2026-01-01');
      expect(g.weeks, hasLength(53));
      expect(g.weeks.every((w) => w.length == 7), isTrue);
      final days = g.weeks.expand((w) => w).whereType<HeatCell>().toList();
      expect(days, hasLength(365));
      expect(days.last.day, '2026-12-31');
      expect(cell(g, '2026-01-05')!.kind, CellKind.beforeStart);
      expect(cell(g, '2026-11-25')!.kind, CellKind.showedUp);
      expect(cell(g, '2026-11-26')!.kind, CellKind.missed);
      expect(cell(g, '2026-12-31')!.kind, CellKind.future);
    });

    test('an earlier year', () {
      final g = yearGrid(
        snap(
          attempts: [att(1, '2025-12-30')],
          days: ['2025-12-30', '2026-01-02'],
        ),
        today,
        2025,
      );
      final days = g.weeks.expand((w) => w).whereType<HeatCell>().toList();
      expect(days.first.day, '2025-01-01');
      expect(days.last.day, '2025-12-31');
      expect(cell(g, '2025-12-29')!.kind, CellKind.beforeStart);
      expect(cell(g, '2025-12-30')!.kind, CellKind.showedUp);
      expect(cell(g, '2025-12-31')!.kind, CellKind.missed);
      expect(cell(g, '2026-01-02'), isNull);
    });

    test('years run from the start to today, newest first', () {
      expect(
        historyYears(
          snap(attempts: [att(1, '2024-06-01')], days: const []),
          today,
        ),
        [2026, 2025, 2024],
      );
      expect(
        historyYears(
          snap(attempts: [att(1, '2026-11-25')], days: const []),
          today,
        ),
        [2026],
      );
    });
  });

  group('stats', () {
    test('totals, best run across a fresh start and the start day', () {
      final s = heatStats(
        snap(
          attempts: [att(1, '2026-11-17'), att(2, '2026-11-20')],
          days: ['2026-11-17', '2026-11-18', '2026-11-19'],
          otherAttemptDays: ['2026-11-20', '2026-11-21', '2026-11-23'],
        ),
        '2026-11-24',
      );
      expect(s.checkIns, 6);
      expect(s.bestRun, 5); // 17-21, then a gap on 22
      expect(s.startDay, '2026-11-17');
    });

    test('today not done does not break the current run', () {
      final s = heatStats(
        snap(
          attempts: [att(1, '2026-11-25')],
          days: ['2026-11-25', '2026-11-26', '2026-11-27'],
        ),
        today,
      );
      expect(s.currentRun, 3);
      expect(s.bestRun, 3);
    });

    test('today done extends the run and counts for best', () {
      final s = heatStats(
        snap(
          attempts: [att(1, '2026-11-26')],
          days: ['2026-11-26', '2026-11-27'],
          tinyDays: ['2026-11-28'],
        ),
        today,
      );
      expect(s.currentRun, 3);
      expect(s.bestRun, 3);
    });

    test('yesterday missed: current run is 0 unless today is done', () {
      final missed = snap(
        attempts: [att(1, '2026-11-24')],
        days: ['2026-11-24', '2026-11-25', '2026-11-26'],
      );
      expect(heatStats(missed, today).currentRun, 0);
      final back = snap(
        attempts: [att(1, '2026-11-24')],
        days: ['2026-11-24', '2026-11-25', '2026-11-26', today],
      );
      expect(heatStats(back, today).currentRun, 1);
      expect(heatStats(back, today).bestRun, 3);
    });

    test('% since you started: showed-up days over days since the start, '
        'today only once done', () {
      // Started 25th: 25, 26, 27 are past days; 2 of them done.
      final notYet = snap(
        attempts: [att(1, '2026-11-25')],
        days: ['2026-11-25', '2026-11-27'],
      );
      expect(heatStats(notYet, today).percentSinceStart, 67);
      final done = snap(
        attempts: [att(1, '2026-11-25')],
        days: ['2026-11-25', '2026-11-27', today],
      );
      expect(heatStats(done, today).percentSinceStart, 75);
      final all = snap(
        attempts: [att(1, '2026-11-25')],
        days: ['2026-11-25', '2026-11-26', '2026-11-27'],
      );
      expect(heatStats(all, today).percentSinceStart, 100);
    });

    test('% is unknown on day one before checking in', () {
      final s = heatStats(
        snap(attempts: [att(1, today)], days: const []),
        today,
      );
      expect(s.percentSinceStart, isNull);
      expect(s.currentRun, 0);
      expect(s.checkIns, 0);
    });
  });
}
