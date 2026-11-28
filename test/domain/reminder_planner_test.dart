import 'package:flutter_test/flutter_test.dart';
import 'package:stick/data/repository.dart';
import 'package:stick/domain/daily_lines.dart';
import 'package:stick/domain/day_clock.dart';
import 'package:stick/domain/habit_engine.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/domain/reminder_planner.dart';

const today = '2026-11-20';
String d(int offset) => addDays(today, offset);

// Reminder at 19:00.
Habit habit({String? tiny, int minutes = 1140}) => Habit(
  id: 1,
  name: 'Run',
  tiny: tiny,
  why: 'health',
  reminderMinutes: minutes,
  createdAt: DateTime(2026, 11, 1),
);

Clip clip() => Clip(
  id: 1,
  type: ClipType.voice,
  path: 'clips/1.m4a',
  recordedAt: DateTime(2026, 11, 1),
  dayNumber: 1,
  durationMs: 5000,
  attempt: 1,
);

const flags = Flags(homeStyle: HomeStyle.bigNumber);

Snapshot snap({
  Habit? h,
  int checkedOffsets = 0,
  List<int> checkInOffsets = const [],
  List<Attempt> ended = const [],
  List<Clip> clips = const [],
  Attempt? current,
}) => Snapshot(
  habit: h ?? habit(),
  current:
      current ??
      Attempt(number: 1, startDay: d(-10), quitTarget: quitTargetFor(ended)),
  ended: ended,
  allCheckIns: [
    for (final o in checkInOffsets)
      CheckIn(day: d(o), attempt: (current?.number ?? 1), tiny: false),
  ],
  clips: clips,
  flags: flags,
);

// 2026-11-20 10:00 local, so 19:00 is still ahead.
final morning = DateTime(2026, 11, 20, 10);
final night = DateTime(2026, 11, 20, 21);

void main() {
  test('28 reminders when not yet checked in and time ahead', () {
    final p = planReminders(snap(checkInOffsets: [-3, -2, -1]), morning);
    expect(p.length, 28);
    expect(p.first.at, DateTime(2026, 11, 20, 19));
    expect(p.last.at, DateTime(2026, 12, 17, 19));
    expect(p.first.title, 'Day 4 of Run');
    expect(p.first.body, 'Show up today. Just show up for 2 minutes.');
  });

  test('skips today after check-in', () {
    final p = planReminders(snap(checkInOffsets: [-3, -2, -1, 0]), morning);
    expect(p.length, 27);
    expect(p.first.at, DateTime(2026, 11, 21, 19));
    expect(p.first.id, 101);
    expect(p.first.title, 'Day 5 of Run');
  });

  test('skips today when the time has passed', () {
    final p = planReminders(snap(checkInOffsets: [-3, -2, -1]), night);
    expect(p.first.at, DateTime(2026, 11, 21, 19));
    expect(p.length, 27);
  });

  test('day 3 uses spec wording', () {
    final p = planReminders(snap(checkInOffsets: [-2, -1]), morning);
    expect(p.first.title, 'Day 3. This is where most people quit. Not you.');
    expect(p.first.body, 'Just show up for 2 minutes.');
  });

  test('learned quit day wording', () {
    final ended = [
      Attempt(
        number: 1,
        startDay: d(-30),
        quitTarget: 3,
        firstMissDay: 5,
        finalDay: 5,
        endedDay: d(-12),
      ),
    ];
    final current = Attempt(number: 2, startDay: d(-5), quitTarget: 5);
    final p = planReminders(
      snap(
        ended: ended,
        current: current,
        checkInOffsets: [-4, -3, -2, -1],
        h: habit(tiny: 'put on shoes'),
      ),
      morning,
    );
    expect(p.first.title, 'Day 5. Last time you stopped here.');
    expect(p.first.body, 'Not this time. Just do this: put on shoes.');
  });

  test('future days after no check-in are paused with replay payload when '
      'clips exist', () {
    final p = planReminders(
      snap(checkInOffsets: [-3, -2, -1], clips: [clip()]),
      morning,
    );
    expect(p.first.payload, isNull); // today still normal (day 4)
    for (final r in p.skip(1)) {
      expect(r.title, 'You left yourself a message');
      expect(r.body, 'Day 4 · paused. Tap to hear it.');
      expect(r.payload, 'replay:1');
    }
  });

  test('after check-in tomorrow is normal and later days are paused', () {
    final p = planReminders(
      snap(checkInOffsets: [-3, -2, -1, 0], clips: [clip()]),
      morning,
    );
    expect(p[0].title, 'Day 5 of Run');
    expect(p[0].payload, isNull);
    expect(p[1].title, 'You left yourself a message');
  });

  test('paused without clips has no payload', () {
    final p = planReminders(snap(checkInOffsets: [-3, -2, -1]), night);
    // today skipped; tomorrow (day 21) is anchored on 19th: 2 days -> paused.
    expect(p.first.title, 'Day 4 · paused');
    expect(p.first.body, 'Pick it back up. Just show up for 2 minutes.');
    expect(p.first.payload, isNull);
  });

  test('ids are stable 100 to 127', () {
    final p = planReminders(snap(checkInOffsets: [-1]), morning);
    expect(p.map((r) => r.id), [for (var i = 100; i <= 127; i++) i]);
    // Same ids regardless of skipped day.
    final q = planReminders(snap(checkInOffsets: [-1]), night);
    expect(q.map((r) => r.id), [for (var i = 101; i <= 127; i++) i]);
  });

  test('reminder before 3 am belongs to the previous day key', () {
    // 00:30 reminder for day key 20 fires on calendar date 21 at 00:30.
    final p = planReminders(
      snap(h: habit(minutes: 30), checkInOffsets: [-1]),
      morning,
    );
    expect(p.first.at, DateTime(2026, 11, 21, 0, 30));
    expect(p.first.id, 100);
  });

  test('before 3 am now still counts as the previous day', () {
    // 01:00 on the 21st is still day key 20; its 00:30 reminder has passed.
    final p = planReminders(
      snap(h: habit(minutes: 30), checkInOffsets: [-1]),
      DateTime(2026, 11, 21, 1),
    );
    expect(p.first.id, 101);
    expect(p.first.at, DateTime(2026, 11, 22, 0, 30));
  });

  test('slot shifts ids so two habits never collide', () {
    final a = planReminders(snap(), morning, slot: 0).map((r) => r.id).toSet();
    final b = planReminders(snap(), morning, slot: 1).map((r) => r.id).toSet();
    expect(a.intersection(b), isEmpty);
    expect(a.every((id) => id >= 100 && id < 200), isTrue);
    expect(b.every((id) => id >= 200 && id < 300), isTrue);
  });

  test('a normal reminder carries the day\'s line', () {
    final p = planReminders(snap(checkInOffsets: [-3, -2, -1]), morning);
    expect(p.first.line, dailyLineFor(today));
    expect(p[1].line, isNull); // tomorrow is paused
    final q = planReminders(snap(checkInOffsets: [-3, -2, -1, 0]), morning);
    expect(q.first.line, dailyLineFor(d(1)));
  });

  test('a reminder before 3 am uses its planned day key', () {
    final p = planReminders(
      snap(h: habit(minutes: 60), checkInOffsets: [-3, -2, -1]),
      morning,
    );
    expect(p.first.at, DateTime(2026, 11, 21, 1));
    expect(p.first.line, dailyLineFor(today));
  });

  test('the quit-day, paused and message reminders carry no line', () {
    final quit = planReminders(snap(checkInOffsets: [-2, -1]), morning);
    expect(quit.first.title, startsWith('Day 3.'));
    expect(quit.first.line, isNull);
    final paused = planReminders(snap(checkInOffsets: [-3, -2, -1]), night);
    expect(paused.first.title, 'Day 4 · paused');
    expect(paused.first.line, isNull);
    final msg = planReminders(
      snap(checkInOffsets: [-3, -2, -1], clips: [clip()]),
      morning,
    );
    expect(msg[1].payload, 'replay:1');
    expect(msg[1].line, isNull);
  });

  group('named (2+ habits get reminders)', () {
    test('quit-day, paused and message titles start with the habit', () {
      final quit = planReminders(
        snap(checkInOffsets: [-2, -1]),
        morning,
        named: true,
      );
      expect(
        quit.first.title,
        'Run · Day 3. This is where most people quit. Not you.',
      );
      final paused = planReminders(
        snap(checkInOffsets: [-3, -2, -1]),
        night,
        named: true,
      );
      expect(paused.first.title, 'Run · Day 4 · paused');
      final msg = planReminders(
        snap(checkInOffsets: [-3, -2, -1], clips: [clip()]),
        morning,
        named: true,
      );
      expect(msg[1].title, 'Run: you left yourself a message');
      expect(msg[1].body, 'Day 4 · paused. Tap to hear it.');
      expect(msg[1].payload, 'replay:1');
    });

    test('learned quit day names the habit', () {
      final ended = [
        Attempt(
          number: 1,
          startDay: d(-30),
          quitTarget: 3,
          firstMissDay: 5,
          finalDay: 5,
          endedDay: d(-12),
        ),
      ];
      final current = Attempt(number: 2, startDay: d(-5), quitTarget: 5);
      final p = planReminders(
        snap(ended: ended, current: current, checkInOffsets: [-4, -3, -2, -1]),
        morning,
        named: true,
      );
      expect(p.first.title, 'Run · Day 5. Last time you stopped here.');
    });

    test('the normal reminder already names it and stays the same', () {
      final p = planReminders(
        snap(checkInOffsets: [-3, -2, -1]),
        morning,
        named: true,
      );
      expect(p.first.title, 'Day 4 of Run');
    });
  });

  group('replay payload', () {
    test('carries the habit id', () {
      expect(replayPayloadFor(7), 'replay:7');
      expect(parseReplayPayload('replay:7'), (habitId: 7));
    });

    test('plain replay (1.1 reminders) means the selected habit', () {
      expect(parseReplayPayload('replay'), (habitId: null));
    });

    test('anything else is not a replay', () {
      expect(parseReplayPayload(null), isNull);
      expect(parseReplayPayload(''), isNull);
      expect(parseReplayPayload('replay:x'), isNull);
      expect(parseReplayPayload('other'), isNull);
    });
  });

  group('planAllReminders', () {
    Snapshot other() => snap(
      h: Habit(
        id: 2,
        name: 'Read',
        tiny: null,
        why: 'calm',
        reminderMinutes: 1140,
        createdAt: DateTime(2026, 11, 1),
      ),
      checkInOffsets: [-2, -1],
    );

    test('one habit keeps the plain wording', () {
      final p = planAllReminders([
        snap(checkInOffsets: [-2, -1]),
      ], morning);
      expect(p.first.title, 'Day 3. This is where most people quit. Not you.');
    });

    test('two habits are named, in their own slots', () {
      final p = planAllReminders([
        snap(checkInOffsets: [-2, -1]),
        other(),
      ], morning);
      expect(p.length, 56);
      expect(p[0].title, startsWith('Run · Day 3.'));
      expect(p[0].id, 100);
      expect(p[28].title, startsWith('Read · Day 3.'));
      expect(p[28].id, 200);
    });
  });
}
