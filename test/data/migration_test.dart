import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/data/database.dart';
import 'package:stick/data/repository.dart';
import 'package:stick/domain/models.dart';

import '../generated_migrations/schema.dart';
import '../generated_migrations/schema_v1.dart' as v1;

/// Drift stores dates as unix seconds.
int _secs(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

/// A 1.1 tester's database: habit 1 "Walk", attempt 1 ended (first miss on
/// day 3), attempt 2 open with 4 check-ins, two clips (one kept across a
/// fresh start) and flags with the day-4 moment already seen.
Future<void> _seedV1(v1.DatabaseAtV1 old, {required int openQuitTarget}) async {
  await old
      .into(old.habits)
      .insert(
        v1.HabitsCompanion.insert(
          id: const Value(1),
          name: 'Walk',
          why: 'Head clear',
          reminderMinutes: 480,
          createdAt: _secs(DateTime(2026, 11, 1, 9)),
          quizQuitDay: const Value('day3'),
        ),
      );
  await old
      .into(old.attempts)
      .insert(
        v1.AttemptsCompanion.insert(
          number: const Value(1),
          startDay: '2026-11-01',
          quitTarget: 3,
          firstMissDay: const Value(3),
          finalDay: const Value(2),
          endedDay: const Value('2026-11-05'),
        ),
      );
  await old
      .into(old.attempts)
      .insert(
        v1.AttemptsCompanion.insert(
          number: const Value(2),
          startDay: '2026-11-05',
          quitTarget: openQuitTarget,
        ),
      );
  for (final day in ['2026-11-05', '2026-11-06', '2026-11-07', '2026-11-08']) {
    await old
        .into(old.checkIns)
        .insert(v1.CheckInsCompanion.insert(day: day, attempt: 2, tiny: 0));
  }
  await old
      .into(old.clips)
      .insert(
        v1.ClipsCompanion.insert(
          type: 'voice',
          path: 'clips/1.m4a',
          attempt: 0,
          recordedAt: _secs(DateTime(2026, 10, 20, 9)),
          dayNumber: 1,
          durationMs: 3000,
        ),
      );
  await old
      .into(old.clips)
      .insert(
        v1.ClipsCompanion.insert(
          type: 'video',
          path: 'clips/2.mp4',
          attempt: 2,
          recordedAt: _secs(DateTime(2026, 11, 5, 9)),
          dayNumber: 1,
          durationMs: 5000,
        ),
      );
  await old
      .into(old.flags)
      .insert(
        v1.FlagsCompanion.insert(
          id: const Value(1),
          day4Celebrated: const Value(1),
          lastWeeklyReplayDayNumber: const Value(7),
          homeStyle: const Value('road'),
        ),
      );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// Seeds schema 1, upgrades to 2 (checked against the current schema) and
  /// returns a repository on the upgraded database.
  Future<StickRepository> upgraded({int openQuitTarget = 3}) async {
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    await _seedV1(old, openQuitTarget: openQuitTarget);
    await old.close();
    final db = StickDatabase.forTesting(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 2);
    return StickRepository(db);
  }

  test('1→2 keeps every row and moves it to habit 1', () async {
    final repo = await upgraded();
    final s = (await repo.load(1))!;
    expect(s.habit.id, 1);
    expect(s.habit.name, 'Walk');
    expect(s.habit.lastWeeklyReplayDayNumber, 7);
    expect(s.habit.archived, isFalse);
    expect(s.habit.position, 0);
    expect(s.habit.dayFourteenShown, isFalse);
    expect(s.ended.single.firstMissDay, 3);
    expect(s.current.number, 2);
    expect(s.currentCheckIns, hasLength(4));
    expect(s.clips, hasLength(2));
    expect(s.clips.map((c) => c.attempt), [0, 2]);
    expect(s.flags.homeStyle, HomeStyle.road);
    expect(s.flags.selectedHabitId, 1);
    expect(s.flags.freeHabitId, isNull);
    expect(s.flags.proSource, isNull);
    expect((await repo.habits()).map((h) => h.id), [1]);
  });

  test(
    '1→2 marks the open attempt celebrated when it is past its wall',
    () async {
      final repo = await upgraded(openQuitTarget: 3); // day 5 > 3
      final s = (await repo.load(1))!;
      expect(s.current.wallCelebrated, isTrue);
      expect(s.ended.single.wallCelebrated, isTrue);
    },
  );

  test(
    '1→2 leaves the open attempt uncelebrated when not past its wall',
    () async {
      final repo = await upgraded(openQuitTarget: 7); // day 5 <= 7
      final s = (await repo.load(1))!;
      expect(s.current.wallCelebrated, isFalse);
      expect(s.ended.single.wallCelebrated, isTrue);
    },
  );

  test('1→2 on a pre-1.1 database (missing columns) starts empty', () async {
    final db = StickDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          // Schema 1 before 1.1: habits had no emoji, template or quiz.
          raw.execute(
            'CREATE TABLE habits (id INTEGER NOT NULL PRIMARY KEY, '
            'name TEXT NOT NULL, tiny TEXT, why TEXT NOT NULL, '
            'reminder_minutes INTEGER NOT NULL, created_at INTEGER NOT NULL)',
          );
          raw.execute(
            "INSERT INTO habits VALUES (1, 'Walk', NULL, 'x', 480, 0)",
          );
          raw.execute(
            'CREATE TABLE attempts (number INTEGER NOT NULL PRIMARY KEY, '
            'start_day TEXT NOT NULL, quit_target INTEGER NOT NULL, '
            'first_miss_day INTEGER, resumed_day TEXT, final_day INTEGER, '
            'ended_day TEXT)',
          );
          raw.execute(
            "INSERT INTO attempts VALUES (1, '2026-11-01', 3, NULL, NULL, "
            'NULL, NULL)',
          );
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(db.close);
    final repo = StickRepository(db);
    expect(await repo.load(1), isNull);
    expect(await repo.habits(), isEmpty);
    expect(await repo.flags(), defaultFlags);
  });

  test('a fresh install creates schema 2 directly', () async {
    final db = StickDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = StickRepository(db);
    expect(await repo.habits(), isEmpty);
    expect(await repo.flags(), defaultFlags);
    expect(db.schemaVersion, 2);
  });
}
