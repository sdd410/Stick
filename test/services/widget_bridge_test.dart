import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/services/widget_bridge.dart';

class FakeWidgetSink implements WidgetSink {
  final pushed = <WidgetPayload>[];
  bool throws = false;

  @override
  Future<void> push(WidgetPayload p) async {
    pushed.add(p);
    if (throws) throw StateError('boom');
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
        'doneDay': null,
      },
    ]);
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

    setUp(() {
      db = db_.StickDatabase.forTesting(NativeDatabase.memory());
      widgets = FakeWidgetSink();
      c = StickController(
        repo: StickRepository(db),
        clock: () => DateTime(2026, 11, 28, 12),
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

    test('a failing widget sink never breaks an op', () async {
      widgets.throws = true;
      await c.open();
      await c.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      await c.checkIn();
      expect(c.home!.checkedInToday, isTrue);
    });
  });
}
