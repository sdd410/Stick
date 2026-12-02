import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/daily_lines.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/services/widget_bridge.dart';

class FakeWidgetSink implements WidgetSink {
  final pushed = <WidgetPayload>[];
  List<String> kinds = const [];
  bool throws = false;

  @override
  Future<void> push(WidgetPayload p) async {
    pushed.add(p);
    if (throws) throw StateError('boom');
  }

  @override
  Future<List<String>> installedKinds() async {
    if (throws) throw StateError('boom');
    return kinds;
  }
}

class _NoReminders implements ReminderSink {
  @override
  Future<void> reschedule(List<Snapshot> habits, DateTime now) async {}

  @override
  Future<bool> requestPermission() async => true;
}

Habit _habit(int id, String name, {bool archived = false}) => Habit(
  id: id,
  name: name,
  tiny: null,
  why: 'x',
  reminderMinutes: 1140,
  createdAt: DateTime(2026, 11, 1),
  emoji: '🚶',
  archived: archived,
  position: id,
);

HomeState _home({required int day, bool checkedIn = false}) => HomeState(
  attemptNumber: 1,
  dayNumber: day,
  checkedInToday: checkedIn,
  paused: false,
  rescue: RescueReason.none,
  quitTarget: 3,
  lastQuitDay: null,
  showWall: false,
  wallKnown: false,
  weeklyReplayDue: false,
  clipPrompt: false,
  firstMissToRecord: null,
);

void main() {
  const today = '2026-11-28';

  test('payload excludes archived and read-only habits', () {
    final p = widgetPayloadFor(
      habits: [
        _habit(1, 'Walk'),
        _habit(2, 'Read'),
        _habit(3, 'Old', archived: true),
      ],
      // Archived habits have no home state; habit 2 is read-only.
      homes: {1: _home(day: 4), 2: _home(day: 2)},
      usable: {1},
      pro: true,
      today: today,
    );
    expect([for (final h in p.habits) h.id], [1]);
    expect(p.habits.single.name, 'Walk');
    expect(p.habits.single.emoji, '🚶');
    expect(p.habits.single.label, 'Day 4');
  });

  test('doneDay is today only when checked in today', () {
    final p = widgetPayloadFor(
      habits: [_habit(1, 'Walk'), _habit(2, 'Read')],
      homes: {1: _home(day: 5, checkedIn: true), 2: _home(day: 2)},
      usable: {1, 2},
      pro: true,
      today: today,
    );
    expect(p.habits[0].doneDay, today);
    expect(p.habits[1].doneDay, isNull);
  });

  test('payload says pro=false for free users', () {
    final p = widgetPayloadFor(
      habits: [_habit(1, 'Walk')],
      homes: {1: _home(day: 1)},
      usable: {1},
      pro: false,
      today: today,
    );
    expect(p.pro, isFalse);
    final json = jsonDecode(p.encode()) as Map<String, Object?>;
    expect(json['pro'], false);
    expect(json['habits'], [
      {
        'id': 1,
        'emoji': '🚶',
        'name': 'Walk',
        'label': 'Day 1',
        'day': 1,
        'next': 7,
        'doneDay': null,
        'checkIns': <String>[],
      },
    ]);
  });

  test('day is the number Home shows, next is the next milestone', () {
    final p = widgetPayloadFor(
      habits: [_habit(1, 'Walk')],
      homes: {1: _home(day: 15)},
      usable: {1},
      pro: true,
      today: today,
    );
    expect(p.habits.single.day, 15);
    expect(p.habits.single.label, 'Day 15');
    expect(p.habits.single.next, 21);
  });

  test('milestones: 7, 14, 21, 30, 60, 100, then every 100', () {
    expect(nextMilestone(1), 7);
    expect(nextMilestone(6), 7);
    expect(nextMilestone(7), 14);
    expect(nextMilestone(14), 21);
    expect(nextMilestone(21), 30);
    expect(nextMilestone(30), 60);
    expect(nextMilestone(59), 60);
    expect(nextMilestone(60), 100);
    expect(nextMilestone(100), 200);
    expect(nextMilestone(250), 300);
  });

  test('checkIns keeps only the last 7 days, oldest first', () {
    final p = widgetPayloadFor(
      habits: [_habit(1, 'Walk')],
      homes: {1: _home(day: 9, checkedIn: true)},
      usable: {1},
      pro: true,
      today: today,
      checkIns: {
        1: [
          '2026-11-28',
          '2026-11-20', // 8 days back: dropped
          '2026-11-22', // 6 days back: kept
          '2026-11-25',
        ],
      },
    );
    expect(p.habits.single.checkIns, [
      '2026-11-22',
      '2026-11-25',
      '2026-11-28',
    ]);
  });

  test('lines hold the daily line for today-1 to today+7', () {
    final p = widgetPayloadFor(
      habits: [_habit(1, 'Walk')],
      homes: {1: _home(day: 3)},
      usable: {1},
      pro: true,
      today: today,
    );
    expect(p.lines.keys, [
      '2026-11-27',
      '2026-11-28',
      '2026-11-29',
      '2026-11-30',
      '2026-12-01',
      '2026-12-02',
      '2026-12-03',
      '2026-12-04',
      '2026-12-05',
    ]);
    expect(p.lines[today], dailyLineFor(today));
    expect(p.lines['2026-12-05'], dailyLineFor('2026-12-05'));
    final json = jsonDecode(p.encode()) as Map<String, Object?>;
    expect((json['lines'] as Map)[today], dailyLineFor(today));
  });

  test('only stick://home?habit=N asks for Home with that habit', () {
    expect(homeHabitOf(Uri.parse('stick://home?habit=3')), 3);
    expect(homeHabitOf(Uri.parse('stick://home')), isNull);
    expect(isHomeWidgetUri(Uri.parse('stick://home')), isTrue);
    expect(isHomeWidgetUri(Uri.parse('stick://open')), isFalse);
    expect(homeHabitOf(Uri.parse('stick://open?habit=3')), isNull);
    expect(homeHabitOf(null), isNull);
  });

  test('only stick://pro opens the Pro screen', () {
    expect(isProWidgetUri(Uri.parse('stick://pro')), isTrue);
    expect(isProWidgetUri(Uri.parse('stick://open')), isFalse);
    expect(isProWidgetUri(null), isFalse);
  });

  group('controller', () {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    late db_.StickDatabase db;
    late FakeWidgetSink widgets;
    late StickController c;
    late DateTime now;

    setUp(() {
      db = db_.StickDatabase.forTesting(NativeDatabase.memory());
      widgets = FakeWidgetSink();
      now = DateTime(2026, 11, 28, 12);
      c = StickController(
        repo: StickRepository(db),
        clock: () => now,
        reminders: _NoReminders(),
        widgets: widgets,
        allPro: true,
      );
    });
    tearDown(() => db.close());

    test('the controller pushes a payload after a check-in', () async {
      await c.open();
      expect(widgets.pushed, isNotEmpty); // open pushes too
      await c.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      expect(widgets.pushed.last.habits.single.doneDay, isNull);
      await c.checkIn();
      final last = widgets.pushed.last;
      expect(last.pro, isTrue);
      expect(last.habits.single.name, 'Walk');
      expect(last.habits.single.label, 'Day ${c.home!.dayNumber}');
      expect(last.habits.single.doneDay, '2026-11-28');
    });

    test('checkIns hold the current attempt only', () async {
      now = DateTime(2026, 11, 26, 12);
      await c.open();
      await c.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      await c.checkIn();
      now = DateTime(2026, 11, 27, 12);
      await c.open();
      await c.checkIn();
      expect(widgets.pushed.last.habits.single.checkIns, [
        '2026-11-26',
        '2026-11-27',
      ]);
      expect(widgets.pushed.last.habits.single.day, c.home!.dayNumber);
      now = DateTime(2026, 11, 28, 12);
      await c.open();
      await c.resetAttempt();
      expect(widgets.pushed.last.habits.single.checkIns, isEmpty);
    });

    test('a check-in before 3 am counts for the day before', () async {
      now = DateTime(2026, 11, 27, 12);
      await c.open();
      await c.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      now = DateTime(2026, 11, 28, 2);
      await c.open();
      await c.checkIn();
      final h = widgets.pushed.last.habits.single;
      expect(h.checkIns, ['2026-11-27']);
      expect(h.doneDay, '2026-11-27');
      // Before 3 am, today's line is the previous day's.
      final lines = widgets.pushed.last.lines;
      expect(lines['2026-11-27'], dailyLineFor('2026-11-27'));
      expect(lines.keys.first, '2026-11-26');
      expect(lines.keys.last, '2026-12-04');
    });

    test('a failing widget sink never breaks an op', () async {
      widgets.throws = true;
      await c.open();
      await c.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      await c.checkIn();
      expect(c.home!.checkedInToday, isTrue);
    });
  });

  test('kindForClassName maps known providers and drops unknown ones', () {
    expect(HomeWidgetSink.kindForClassName('StickWidgetProvider'), 'compact');
    expect(HomeWidgetSink.kindForClassName('.StickBigWidgetProvider'), 'big');
    expect(
      HomeWidgetSink.kindForClassName(
        'com.th3on3guy.stick.StickWeekWidgetProvider',
      ),
      'week',
    );
    expect(
      HomeWidgetSink.kindForClassName('StickRingWidgetProvider'),
      'milestone',
    );
    expect(HomeWidgetSink.kindForClassName('StickCardWidgetProvider'), 'card');
    expect(HomeWidgetSink.kindForClassName('UnknownProvider'), isNull);
    expect(HomeWidgetSink.kindForClassName(''), isNull);
    expect(HomeWidgetSink.kindForClassName(null), isNull);
  });
}
