import 'dart:io';

import 'package:drift/drift.dart' show Migrator, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/domain/onboarding.dart';

final _habit = Habit(
  id: 0,
  name: 'Walk',
  tiny: 'Shoes on',
  why: 'Head clear',
  reminderMinutes: 480,
  createdAt: DateTime(2026, 11, 20, 9),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  late StickRepository repo;

  setUp(() {
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    repo = StickRepository(db);
  });
  tearDown(() => db.close());

  test('load returns null before setup', () async {
    expect(await repo.load(1), isNull);
    expect(await repo.habits(), isEmpty);
    expect(await repo.flags(), defaultFlags);
  });

  test('createHabit stores emoji, template and quiz answers', () async {
    final h = _habit.copyWith(
      emoji: '🚶',
      templateId: 'walk',
      quizQuitDay: QuitDayAnswer.day3,
      quizReason: QuitReason.tired,
    );
    final id = await repo.createHabit(h, '2026-11-20');
    expect((await repo.load(id))!.habit, h.copyWith(id: id));
  });

  test('a habit without template or quiz keeps the default emoji', () async {
    await repo.createHabit(_habit, '2026-11-20');
    final h = (await repo.load(1))!.habit;
    expect(h.emoji, '⭐');
    expect(h.templateId, isNull);
    expect(h.quizQuitDay, isNull);
    expect(h.quizReason, isNull);
  });

  test('the quiz answer sets attempt 1 quit target', () async {
    final a = await repo.createHabit(
      _habit.copyWith(quizQuitDay: QuitDayAnswer.weekOrTwo),
      '2026-11-20',
    );
    expect((await repo.load(a))!.current.quitTarget, 7);
    final b = await repo.createHabit(
      _habit.copyWith(quizQuitDay: QuitDayAnswer.day2),
      '2026-11-21',
    );
    expect((await repo.load(b))!.current.quitTarget, 2);
  });

  test('createHabit makes attempt 1 with quitTarget 3', () async {
    final id = await repo.createHabit(_habit, '2026-11-20');
    expect(id, 1);
    final s = (await repo.load(1))!;
    expect(s.habit, _habit.copyWith(id: 1));
    expect(s.current.number, 1);
    expect(s.current.quitTarget, 3);
    expect(s.current.startDay, '2026-11-20');
    expect(s.current.wallCelebrated, isFalse);
    expect(s.ended, isEmpty);
    expect(s.flags.homeStyle, HomeStyle.bigNumber);
    expect(s.flags.selectedHabitId, 1);
    expect(s.habit.lastWeeklyReplayDayNumber, isNull);
  });

  test('createHabit returns increasing ids and positions', () async {
    expect(await repo.createHabit(_habit, '2026-11-20'), 1);
    expect(
      await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-21'),
      2,
    );
    final hs = await repo.habits();
    expect(hs.map((h) => h.id), [1, 2]);
    expect(hs.map((h) => h.position), [0, 1]);
    expect(hs.map((h) => h.name), ['Walk', 'Read']);
    expect((await repo.flags()).selectedHabitId, 2);
  });

  test('habits() orders by position, then id, archived included', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-20');
    await repo.createHabit(_habit.copyWith(name: 'Code'), '2026-11-20');
    final hs = await repo.habits();
    await repo.updateHabit(hs[0].copyWith(position: 5, archived: true));
    await repo.updateHabit(hs[2].copyWith(position: 1));
    final again = await repo.habits();
    expect(again.map((h) => h.id), [2, 3, 1]);
    expect(again.last.archived, isTrue);
  });

  test('updateHabit stores the per-habit flags', () async {
    final id = await repo.createHabit(_habit, '2026-11-20');
    final h = (await repo.load(id))!.habit.copyWith(
      name: 'Walk more',
      lastWeeklyReplayDayNumber: 7,
      dayFourteenShown: true,
      archived: true,
      position: 3,
    );
    await repo.updateHabit(h);
    expect((await repo.load(id))!.habit, h);
  });

  test('a second habit has its own attempts and check-ins', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-20');
    expect(await repo.checkIn(2, '2026-11-20', tiny: false), isTrue);
    await repo.resetAttempt(2, '2026-11-21');
    final one = (await repo.load(1))!;
    final two = (await repo.load(2))!;
    expect(one.currentCheckIns, isEmpty);
    expect(one.allCheckIns, isEmpty);
    expect(one.current.number, 1);
    expect(one.ended, isEmpty);
    expect(two.allCheckIns, hasLength(1));
    expect(two.current.number, 2);
  });

  test('the same day can be checked in on two habits', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-20');
    expect(await repo.checkIn(1, '2026-11-20', tiny: false), isTrue);
    expect(await repo.checkIn(2, '2026-11-20', tiny: false), isTrue);
  });

  test('second check-in same day is ignored', () async {
    await repo.createHabit(_habit, '2026-11-20');
    expect(await repo.checkIn(1, '2026-11-20', tiny: false), isTrue);
    expect(await repo.checkIn(1, '2026-11-20', tiny: true), isFalse);
    final s = (await repo.load(1))!;
    expect(s.allCheckIns, hasLength(1));
    expect(s.allCheckIns.single.tiny, isFalse);
  });

  test('same day may be checked in again in a new attempt', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.checkIn(1, '2026-11-20', tiny: false);
    await repo.resetAttempt(1, '2026-11-20');
    expect(await repo.checkIn(1, '2026-11-20', tiny: false), isTrue);
    final s = (await repo.load(1))!;
    expect(s.allCheckIns, hasLength(2));
    expect(s.currentCheckIns, hasLength(1));
    expect(s.currentCheckIns.single.attempt, 2);
  });

  test('recordFirstMiss writes once', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.recordFirstMiss(1, 5);
    await repo.recordFirstMiss(1, 9);
    expect((await repo.load(1))!.current.firstMissDay, 5);
  });

  test('pickBackUp sets resumedDay', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.pickBackUp(1, '2026-11-25');
    expect((await repo.load(1))!.current.resumedDay, '2026-11-25');
  });

  test('resetAttempt stores finalDay and uses learned quit target', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.checkIn(1, '2026-11-20', tiny: false);
    await repo.checkIn(1, '2026-11-21', tiny: false);
    await repo.recordFirstMiss(1, 5);
    await repo.resetAttempt(1, '2026-11-27');
    final s = (await repo.load(1))!;
    expect(s.ended, hasLength(1));
    expect(s.ended.single.finalDay, 3); // 2 check-ins + 1
    expect(s.ended.single.endedDay, '2026-11-27');
    expect(s.current.number, 2);
    expect(s.current.quitTarget, 5);
    expect(s.current.startDay, '2026-11-27');
    expect(s.currentCheckIns, isEmpty);
    expect(s.allCheckIns, hasLength(2));
  });

  test('markWallCelebrated marks only that habit\'s attempt', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-20');
    await repo.markWallCelebrated(2, 1);
    expect((await repo.load(2))!.current.wallCelebrated, isTrue);
    expect((await repo.load(1))!.current.wallCelebrated, isFalse);
    // A new attempt gets the moment again.
    await repo.resetAttempt(2, '2026-11-25');
    final s = (await repo.load(2))!;
    expect(s.current.wallCelebrated, isFalse);
    expect(s.ended.single.wallCelebrated, isTrue);
  });

  test('flags and clips round trip', () async {
    await repo.createHabit(_habit, '2026-11-20');
    final f = Flags(
      homeStyle: HomeStyle.road,
      checkInMode: CheckInMode.tap,
      tipsSeen: true,
      selectedHabitId: 1,
      freeHabitId: 1,
      proSource: ProSource.lifetime,
      proCheckedAt: DateTime(2026, 11, 28, 10),
    );
    await repo.setFlags(f);
    final at = DateTime(2026, 11, 21, 8);
    final c = await repo.addClip(
      1,
      ClipType.video,
      '/x/a.mp4',
      2,
      4000,
      at,
      attempt: 1,
    );
    var s = (await repo.load(1))!;
    expect(s.flags, f);
    expect(await repo.flags(), f);
    expect(s.clips, [c]);
    await repo.deleteClip(c.id);
    s = (await repo.load(1))!;
    expect(s.clips, isEmpty);
  });

  test('clips belong to their habit', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-20');
    final c = await repo.addClip(
      2,
      ClipType.voice,
      'clips/1.m4a',
      1,
      1000,
      DateTime(2026),
      attempt: 1,
    );
    expect((await repo.load(1))!.clips, isEmpty);
    expect((await repo.load(2))!.clips, [c]);
    expect(await repo.allClips(), [c]);
  });

  test('freshStart keepClips false clears that habit', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.checkIn(1, '2026-11-20', tiny: false);
    await repo.addClip(
      1,
      ClipType.voice,
      '/x/a.m4a',
      1,
      1000,
      DateTime(2026),
      attempt: 1,
    );
    final paths = await repo.freshStart(1, keepClips: false);
    expect(paths, ['/x/a.m4a']);
    expect(await repo.load(1), isNull);
    expect(await repo.habits(), isEmpty);
    expect(await db.select(db.clips).get(), isEmpty);
    expect(await db.select(db.checkIns).get(), isEmpty);
    expect(await db.select(db.attempts).get(), isEmpty);
    expect((await repo.flags()).selectedHabitId, isNull);
  });

  test('freshStart leaves the other habits alone', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-20');
    await repo.checkIn(1, '2026-11-20', tiny: false);
    await repo.checkIn(2, '2026-11-20', tiny: false);
    await repo.addClip(
      1,
      ClipType.voice,
      'clips/1.m4a',
      1,
      1000,
      DateTime(2026),
      attempt: 1,
    );
    await repo.setFlags((await repo.flags()).copyWith(selectedHabitId: 1));
    final before = (await repo.load(1))!;
    expect(await repo.freshStart(2, keepClips: false), isEmpty);
    expect(await repo.load(1), before);
    expect(await repo.load(2), isNull);
  });

  test('freshStart(keepClips: true) moves clips to habit 0 and the next createHabit adopts them', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.addClip(
      1,
      ClipType.voice,
      '/x/a.m4a',
      1,
      1000,
      DateTime(2026),
      attempt: 1,
    );
    final paths = await repo.freshStart(1, keepClips: true);
    expect(paths, isEmpty);
    expect(await repo.load(1), isNull);
    final rows = await db.select(db.clips).get();
    expect(rows.single.habitId, 0);
    expect(rows.single.attempt, 0);
    expect((await repo.allClips()).single.attempt, 0);

    final id = await repo.createHabit(_habit, '2026-12-01');
    expect(id, 1); // max(id) + 1 over the remaining habits
    final s = (await repo.load(id))!;
    expect(s.current.number, 1);
    expect(s.clips, hasLength(1));
    expect(s.clips.single.attempt, 0);
  });

  group('replaceHabit', () {
    Future<void> three() async {
      await repo.createHabit(_habit, '2026-11-20');
      await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-20');
      await repo.createHabit(_habit.copyWith(name: 'Draw'), '2026-11-20');
      await repo.checkIn(2, '2026-11-20', tiny: false);
      await repo.addClip(
        2,
        ClipType.voice,
        'clips/b.m4a',
        1,
        1000,
        DateTime(2026),
        attempt: 1,
      );
    }

    test('swaps in the new habit at the old one\'s position, selected, and '
        'moves kept clips onto it', () async {
      await three();
      final before = (await repo.load(1))!;
      final r = await repo.replaceHabit(
        2,
        _habit.copyWith(name: 'Run'),
        '2026-11-25',
        keepClips: true,
      );
      expect(r.deletedPaths, isEmpty);
      expect((await repo.habits()).map((h) => h.name), ['Walk', 'Run', 'Draw']);
      expect(await repo.load(2), isNull);
      final after = (await repo.load(1))!;
      expect(after.habit, before.habit);
      expect(after.allCheckIns, before.allCheckIns);
      expect(after.current, before.current);
      final s = (await repo.load(r.id!))!;
      expect(s.habit.name, 'Run');
      expect(s.current.startDay, '2026-11-25');
      expect(s.allCheckIns, isEmpty);
      expect(s.clips.single.path, 'clips/b.m4a');
      expect(s.clips.single.attempt, 0);
      expect((await repo.flags()).selectedHabitId, r.id);
      expect(await db.select(db.checkIns).get(), isEmpty);
    });

    test('without keepClips the old clips are deleted and returned', () async {
      await three();
      final r = await repo.replaceHabit(
        2,
        _habit.copyWith(name: 'Run'),
        '2026-11-25',
        keepClips: false,
      );
      expect(r.deletedPaths, ['clips/b.m4a']);
      expect((await repo.load(r.id!))!.clips, isEmpty);
    });

    test('the free habit moves to the replacement', () async {
      await three();
      await repo.setFlags((await repo.flags()).copyWith(freeHabitId: 2));
      final r = await repo.replaceHabit(
        2,
        _habit.copyWith(name: 'Run'),
        '2026-11-25',
        keepClips: false,
      );
      expect((await repo.flags()).freeHabitId, r.id);
    });

    test('an unknown id changes nothing', () async {
      await three();
      final r = await repo.replaceHabit(
        9,
        _habit.copyWith(name: 'Run'),
        '2026-11-25',
        keepClips: false,
      );
      expect(r.id, isNull);
      expect(await repo.habits(), hasLength(3));
    });
  });

  test('freshStart keeps the global flags (home style, tips)', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.setFlags(
      (await repo.flags()).copyWith(
        homeStyle: HomeStyle.road,
        checkInMode: CheckInMode.tap,
        tipsSeen: true,
      ),
    );
    await repo.freshStart(1, keepClips: false);
    final f = await repo.flags();
    expect(f.homeStyle, HomeStyle.road);
    expect(f.checkInMode, CheckInMode.tap);
    expect(f.tipsSeen, isTrue);
    await repo.createHabit(_habit, '2026-12-01');
    final g = (await repo.load(1))!.flags;
    expect(g.homeStyle, HomeStyle.road);
    expect(g.tipsSeen, isTrue);
  });

  test(
    'freshStart of the selected habit selects the lowest remaining id',
    () async {
      await repo.createHabit(_habit, '2026-11-20');
      await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-20');
      await repo.createHabit(_habit.copyWith(name: 'Code'), '2026-11-20');
      await repo.setFlags((await repo.flags()).copyWith(selectedHabitId: 2));
      await repo.freshStart(2, keepClips: false);
      expect((await repo.flags()).selectedHabitId, 1);
      // Not the selected one: the selection stays.
      await repo.freshStart(3, keepClips: false);
      expect((await repo.flags()).selectedHabitId, 1);
      await repo.freshStart(1, keepClips: false);
      expect((await repo.flags()).selectedHabitId, isNull);
    },
  );

  test('data survives reopening', () async {
    final dir = await Directory.systemTemp.createTemp('stick_db');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/stick.sqlite');
    final db1 = db_.StickDatabase.forTesting(NativeDatabase(file));
    final r1 = StickRepository(db1);
    await r1.createHabit(_habit, '2026-11-20');
    await r1.checkIn(1, '2026-11-20', tiny: true);
    await r1.addClip(
      1,
      ClipType.voice,
      '/x/a.m4a',
      1,
      1000,
      DateTime(2026, 11, 20),
      attempt: 1,
    );
    final before = await r1.load(1);
    await db1.close();

    final db2 = db_.StickDatabase.forTesting(NativeDatabase(file));
    addTearDown(db2.close);
    final after = await StickRepository(db2).load(1);
    expect(after, isNotNull);
    expect(after, before);
  });

  test('enums are stored by name', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.setFlags(
      const Flags(homeStyle: HomeStyle.road, proSource: ProSource.tester),
    );
    await repo.addClip(
      1,
      ClipType.video,
      'clips/1.mp4',
      1,
      1000,
      DateTime(2026),
      attempt: 1,
    );
    final style = await db
        .customSelect('SELECT home_style AS v, pro_source AS p FROM flags')
        .get();
    final type = await db.customSelect('SELECT type AS v FROM clips').get();
    expect(style.single.read<String>('v'), 'road');
    expect(style.single.read<String>('p'), 'tester');
    expect(type.single.read<String>('v'), 'video');
  });

  test('a restored pre-1.1 database is reset instead of breaking', () async {
    final old = db_.StickDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE habits (id INTEGER NOT NULL PRIMARY KEY, '
            'name TEXT NOT NULL, tiny TEXT, why TEXT NOT NULL, '
            'reminder_minutes INTEGER NOT NULL, created_at INTEGER NOT NULL)',
          );
          raw.execute(
            "INSERT INTO habits VALUES (1, 'Walk', NULL, 'x', 480, 0)",
          );
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(old.close);
    final r = StickRepository(old);
    expect(await r.load(1), isNull); // back to setup, not an error screen
    await r.createHabit(_habit, '2026-11-25');
    expect((await r.load(1))!.habit, _habit.copyWith(id: 1));
  });

  test(
    'check-in mode and tips flags round-trip, defaults slide/false',
    () async {
      await repo.createHabit(_habit, '2026-11-20');
      final f = (await repo.load(1))!.flags;
      expect(f.checkInMode, CheckInMode.slide);
      expect(f.tipsSeen, isFalse);
      await repo.setFlags(
        f.copyWith(checkInMode: CheckInMode.tap, tipsSeen: true),
      );
      final g = (await repo.load(1))!.flags;
      expect(g.checkInMode, CheckInMode.tap);
      expect(g.tipsSeen, isTrue);
    },
  );

  test('a database missing the 1.1 flag columns is reset too', () async {
    final old = db_.StickDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE habits (id INTEGER NOT NULL PRIMARY KEY, '
            'name TEXT NOT NULL, tiny TEXT, why TEXT NOT NULL, '
            'reminder_minutes INTEGER NOT NULL, created_at INTEGER NOT NULL, '
            "emoji TEXT NOT NULL DEFAULT '⭐', template_id TEXT, "
            'quiz_quit_day TEXT, quiz_reason TEXT)',
          );
          raw.execute(
            'CREATE TABLE flags (id INTEGER NOT NULL PRIMARY KEY, '
            'day4_celebrated INTEGER NOT NULL DEFAULT 0, '
            'last_weekly_replay_day_number INTEGER, '
            "home_style TEXT NOT NULL DEFAULT 'bigNumber')",
          );
          raw.execute(
            "INSERT INTO habits (id, name, why, reminder_minutes, created_at) "
            "VALUES (1, 'Walk', 'x', 480, 0)",
          );
          raw.execute('INSERT INTO flags (id) VALUES (1)');
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(old.close);
    final r = StickRepository(old);
    expect(await r.load(1), isNull);
    expect(await r.habits(), isEmpty);
  });

  test('upgrading from an unknown schema version fails loudly', () async {
    final strategy = db.migration;
    expect(
      () => strategy.onUpgrade(Migrator(db), 4, 5),
      throwsA(isA<UnsupportedError>()),
    );
  });

  test('shareUsage defaults to true and round-trips false', () async {
    expect((await repo.flags()).shareUsage, isTrue);
    expect(defaultFlags.shareUsage, isTrue);
    await repo.setFlags(
      const Flags(homeStyle: HomeStyle.bigNumber, shareUsage: false),
    );
    expect((await repo.flags()).shareUsage, isFalse);
  });

  test('flags round-trip analyticsId and analyticsResetPending', () async {
    await repo.setFlags(
      const Flags(
        homeStyle: HomeStyle.bigNumber,
        analyticsId: 'abc',
        analyticsResetPending: true,
      ),
    );
    final saved = await repo.flags();
    expect(saved.analyticsId, 'abc');
    expect(saved.analyticsResetPending, isTrue);

    await repo.setFlags(saved.copyWith(analyticsId: null));
    final cleared = await repo.flags();
    expect(cleared.analyticsId, isNull);
    expect(cleared.analyticsResetPending, isTrue);
  });

  test('resetAttempt clears only that habit\'s weekly replay marker', () async {
    await repo.createHabit(_habit, '2026-11-20');
    await repo.createHabit(_habit.copyWith(name: 'Read'), '2026-11-20');
    for (final h in await repo.habits()) {
      await repo.updateHabit(h.copyWith(lastWeeklyReplayDayNumber: 7));
    }
    await repo.setFlags(const Flags(homeStyle: HomeStyle.road));
    await repo.resetAttempt(1, '2026-11-25');
    expect((await repo.load(1))!.habit.lastWeeklyReplayDayNumber, isNull);
    expect((await repo.load(2))!.habit.lastWeeklyReplayDayNumber, 7);
    expect((await repo.flags()).homeStyle, HomeStyle.road);
  });
}
