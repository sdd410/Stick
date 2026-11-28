import 'package:flutter_test/flutter_test.dart';
import 'package:stick/data/repository.dart';
import 'package:stick/domain/day_clock.dart';
import 'package:stick/domain/heat_map.dart';
import 'package:stick/domain/models.dart';

Snapshot snap({
  required List<Attempt> attempts,
  required List<String> days,
  List<String> otherAttemptDays = const [],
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
    ],
    clips: const [],
    flags: const Flags(homeStyle: HomeStyle.bigNumber),
  );
}

Attempt att(int n, String start) =>
    Attempt(number: n, startDay: start, quitTarget: 3);

HeatCell? cell(HeatMap m, String day) {
  for (final w in m.weeks) {
    for (final c in w) {
      if (c?.day == day) return c;
    }
  }
  return null;
}

void main() {
  // 2026-11-28 is a Saturday; 2026-11-23 is the Monday of that week.
  test('a day with no check-in after the start is missed; before the start '
      'is beforeStart', () {
    final m = computeHeatMap(
      snap(
        attempts: [att(1, '2026-11-25')],
        days: ['2026-11-25', '2026-11-27'],
      ),
      '2026-11-28',
    );
    expect(cell(m, '2026-11-23')!.kind, CellKind.beforeStart);
    expect(cell(m, '2026-11-24')!.kind, CellKind.beforeStart);
    expect(cell(m, '2026-11-25')!.kind, CellKind.showedUp);
    expect(cell(m, '2026-11-26')!.kind, CellKind.missed);
    expect(cell(m, '2026-11-27')!.kind, CellKind.showedUp);
    expect(cell(m, '2026-11-28')!.kind, CellKind.today);
    expect(cell(m, '2026-11-29'), isNull);
    expect(m.weeks.single.length, 7);
    expect(m.weeks.single[6], isNull);
  });

  test('check-ins from ended attempts count as showed up', () {
    final m = computeHeatMap(
      snap(
        attempts: [att(1, '2026-11-23'), att(2, '2026-11-26')],
        days: ['2026-11-23', '2026-11-24'],
        otherAttemptDays: ['2026-11-26'],
      ),
      '2026-11-27',
    );
    expect(cell(m, '2026-11-23')!.kind, CellKind.showedUp);
    expect(cell(m, '2026-11-24')!.kind, CellKind.showedUp);
    expect(cell(m, '2026-11-25')!.kind, CellKind.missed);
    expect(cell(m, '2026-11-27')!.kind, CellKind.today);
    expect(m.checkIns, 3);
    expect(m.attemptStarts, {'2026-11-26'});
  });

  test('bestRun counts consecutive showed-up days across a fresh start', () {
    final m = computeHeatMap(
      snap(
        attempts: [att(1, '2026-11-17'), att(2, '2026-11-20')],
        days: ['2026-11-17', '2026-11-18', '2026-11-19'],
        otherAttemptDays: ['2026-11-20', '2026-11-21', '2026-11-23'],
      ),
      '2026-11-24',
    );
    expect(m.bestRun, 5); // 17-21, then a gap on 22
    expect(m.weeks.length, 2);
  });

  test('bestRun counts today when done', () {
    final m = computeHeatMap(
      snap(
        attempts: [att(1, '2026-11-26')],
        days: ['2026-11-26', '2026-11-27', '2026-11-28'],
      ),
      '2026-11-28',
    );
    expect(cell(m, '2026-11-28')!.kind, CellKind.todayDone);
    expect(m.bestRun, 3);
  });

  test('today before 3 am is still yesterday', () {
    final today = dayKeyOf(DateTime(2026, 11, 29, 2, 30));
    expect(today, '2026-11-28');
    final m = computeHeatMap(
      snap(attempts: [att(1, '2026-11-26')], days: ['2026-11-26']),
      today,
    );
    expect(cell(m, '2026-11-28')!.kind, CellKind.today);
    expect(cell(m, '2026-11-29'), isNull);
  });

  test('the grid starts on the Monday of the first week', () {
    final m = computeHeatMap(
      snap(attempts: [att(1, '2026-11-18')], days: ['2026-11-18']),
      '2026-11-30',
    );
    expect(m.weeks.first.first!.day, '2026-11-16');
    expect(m.weeks.length, 3);
    expect(m.weeks.last.first!.day, '2026-11-30');
    expect(m.weeks.last[1], isNull);
  });
}
