import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/analytics_events.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/domain/onboarding.dart';
import 'package:stick/services/clip_files.dart';
import 'package:stick/services/widget_bridge.dart';

import '../support/fake_analytics.dart';

class CountingSink implements ReminderSink {
  int reschedules = 0;
  List<Snapshot> last = const [];
  bool permission = true;
  bool throws = false;

  @override
  Future<void> reschedule(List<Snapshot> habits, DateTime now) async {
    reschedules++;
    last = habits;
    if (throws) throw StateError('boom');
  }

  @override
  Future<bool> requestPermission() async => permission;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  late StickRepository repo;
  late CountingSink sink;
  late DateTime now;
  late StickController c;

  setUp(() {
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    repo = StickRepository(db);
    sink = CountingSink();
    now = DateTime(2026, 11, 20, 12);
    c = StickController(
      repo: repo,
      clock: () => now,
      reminders: sink,
      allPro: true,
    );
  });
  tearDown(() => db.close());

  Future<void> setup() => c.createHabit(
    name: 'Walk',
    tiny: 'Shoes on',
    why: 'Head',
    reminderMinutes: 1140,
  );

  test('createHabit passes emoji and quiz answers through', () async {
    await c.open();
    await c.createHabit(
      name: 'Read',
      why: 'x',
      reminderMinutes: 1140,
      emoji: '📖',
      templateId: 'read',
      quizQuitDay: QuitDayAnswer.day2,
      quizReason: QuitReason.busy,
    );
    final h = c.snapshot!.habit;
    expect(h.emoji, '📖');
    expect(h.templateId, 'read');
    expect(h.quizQuitDay, QuitDayAnswer.day2);
    expect(h.quizReason, QuitReason.busy);
  });

  test('updateHabit keeps emoji and quiz answers', () async {
    await c.open();
    await c.createHabit(
      name: 'Read',
      why: 'x',
      reminderMinutes: 1140,
      emoji: '📖',
      quizReason: QuitReason.tired,
    );
    await c.updateHabit(name: 'Read more', why: 'y', reminderMinutes: 600);
    final h = c.snapshot!.habit;
    expect(h.name, 'Read more');
    expect(h.emoji, '📖');
    expect(h.quizReason, QuitReason.tired);
  });

  test('setCheckInMode and markTipsSeen update the flags', () async {
    await c.open();
    await setup();
    await c.setCheckInMode(CheckInMode.tap);
    await c.markTipsSeen();
    expect(c.snapshot!.flags.checkInMode, CheckInMode.tap);
    expect(c.snapshot!.flags.tipsSeen, isTrue);
  });

  test('needs setup on an empty database', () async {
    expect(c.needsSetup, isFalse); // not loaded yet
    await c.open();
    expect(c.needsSetup, isTrue);
    expect(c.home, isNull);
  });

  test('open persists first miss once', () async {
    await setup();
    now = DateTime(2026, 11, 30, 12); // 10 days later, never checked in
    await c.open();
    expect(c.home!.paused, isTrue);
    expect(c.snapshot!.current.firstMissDay, 1);
    // A later, longer gap must not overwrite the stored first miss.
    now = DateTime(2026, 12, 20, 12);
    await c.open();
    expect(c.home!.paused, isTrue);
    expect(c.snapshot!.current.firstMissDay, 1);
  });

  test('checkIn on a rescue day is tiny, otherwise normal', () async {
    await setup();
    await c.checkIn(); // day 1, no rescue
    expect(c.snapshot!.currentCheckIns.single.tiny, isFalse);
    now = DateTime(2026, 11, 21, 12);
    await c.open();
    await c.checkIn(); // day 2, still no rescue
    now = DateTime(2026, 11, 22, 12);
    await c.open();
    expect(c.home!.dayNumber, 3);
    expect(c.home!.rescue, RescueReason.quitDay);
    await c.checkIn();
    expect(c.snapshot!.currentCheckIns.last.tiny, isTrue);
    expect(c.home!.checkedInToday, isTrue);
  });

  test('every change reschedules reminders', () async {
    await c.open();
    // Before setup the sink is told there is nothing to remind about.
    expect(sink.reschedules, 1);
    expect(sink.last, isEmpty);
    var n = 1;
    Future<void> expectBump(Future<void> Function() act) async {
      await act();
      expect(sink.reschedules, ++n);
    }

    await expectBump(setup);
    await expectBump(c.checkIn);
    await expectBump(() => c.setHomeStyle(HomeStyle.road));
    await expectBump(c.markWallSeen);
    await expectBump(c.markWeeklyReplaySeen);
    await expectBump(c.resetAttempt);
    await expectBump(c.pickBackUp);
    await expectBump(c.open);
    expect(c.snapshot!.flags.homeStyle, HomeStyle.road);
  });

  test('changing reminder time reschedules', () async {
    await setup();
    final before = sink.reschedules;
    await c.updateHabit(
      name: 'Walk',
      tiny: null,
      why: 'Head',
      reminderMinutes: 480,
    );
    expect(sink.reschedules, before + 1);
    expect(sink.last.single.habit.reminderMinutes, 480);
    expect(c.snapshot!.habit.tiny, isNull);
    expect(c.snapshot!.habit.createdAt, DateTime(2026, 11, 20, 12));
  });

  Future<void> second() => c.createHabit(
    name: 'Read',
    tiny: 'One page',
    why: 'Calm',
    reminderMinutes: 1200,
  );

  test('a second habit becomes selected and both get reminders', () async {
    await setup();
    await second();
    expect(sink.last.map((s) => s.habit.id), [1, 2]);
    expect(c.selectedHabitId, 2);
    expect(c.snapshot!.habit.name, 'Read');
    expect(c.habits.map((h) => h.id), [1, 2]);
    expect(c.homes.keys, [1, 2]);
    expect(c.remindedHabitIds, {1, 2});
  });

  test('checkIn only touches the selected habit', () async {
    await setup();
    await second();
    await c.checkIn();
    expect(c.homes[2]!.checkedInToday, isTrue);
    expect(c.homes[1]!.checkedInToday, isFalse);
  });

  test('selectHabit switches snapshot and home', () async {
    await setup();
    await second();
    await c.selectHabit(1);
    expect(c.selectedHabitId, 1);
    expect(c.snapshot!.habit.name, 'Walk');
    expect(c.home, same(c.homes[1]));
    // The choice survives a reopen.
    await c.open();
    expect(c.selectedHabitId, 1);
  });

  test('a stale selected id falls back to the first live habit', () async {
    await setup();
    await second();
    await repo.setFlags((await repo.flags()).copyWith(selectedHabitId: 99));
    await c.open();
    expect(c.selectedHabitId, 1);
    expect(c.needsSetup, isFalse);
  });

  test(
    'freshStart on one of two habits keeps the other and its reminders',
    () async {
      await setup();
      await second();
      await c.freshStart(keepClips: false);
      expect(c.needsSetup, isFalse);
      expect(c.habits.map((h) => h.id), [1]);
      expect(c.selectedHabitId, 1);
      expect(sink.last.map((s) => s.habit.id), [1]);
    },
  );

  test(
    'replaceHabit swaps the selected habit for a new one in place',
    () async {
      await setup();
      await second();
      await c.selectHabit(1);
      final readBefore = c.snapshotOf(2)!;
      await c.replaceHabit(
        1,
        keepClips: false,
        name: 'Run',
        why: 'Legs',
        reminderMinutes: 600,
      );
      expect(c.habits.map((h) => h.name), ['Run', 'Read']);
      expect(c.snapshot!.habit.name, 'Run');
      expect(c.home!.dayNumber, 1);
      final readAfter = c.snapshotOf(2)!;
      expect(readAfter.habit, readBefore.habit);
      expect(readAfter.current, readBefore.current);
      expect(sink.last.map((s) => s.habit.name), ['Run', 'Read']);
    },
  );

  test('open records the first miss of every paused habit', () async {
    await setup();
    await second();
    now = DateTime(2026, 11, 30, 12);
    await c.open();
    expect(c.homes[1]!.paused, isTrue);
    expect(c.homes[2]!.paused, isTrue);
    expect(c.homes[1]!.firstMissToRecord, isNull);
    expect(c.homes[2]!.firstMissToRecord, isNull);
  });

  test('freshStart returns to setup', () async {
    await setup();
    await c.freshStart(keepClips: false);
    expect(c.needsSetup, isTrue);
    expect(sink.last, isEmpty); // pending reminders get cancelled
  });

  test('blank tiny is stored as null', () async {
    await c.createHabit(
      name: ' Walk ',
      tiny: '  ',
      why: 'x',
      reminderMinutes: 1140,
    );
    expect(c.snapshot!.habit.tiny, isNull);
    expect(c.snapshot!.habit.name, 'Walk');
  });

  test('a throwing reminder sink does not block setup or open', () async {
    sink.throws = true;
    await c.open();
    expect(c.needsSetup, isTrue);
    await setup();
    expect(c.needsSetup, isFalse);
    expect(c.home!.dayNumber, 1);
    c = StickController(
      repo: repo,
      clock: () => now,
      reminders: sink,
      allPro: true,
    );
    await c.open();
    expect(c.snapshot!.habit.name, 'Walk');
    expect(c.loaded, isTrue);
  });

  test('open during a checkIn leaves consistent state', () async {
    await setup();
    now = DateTime(2026, 11, 21, 12);
    await c.open();
    await Future.wait([c.checkIn(), c.open(), c.checkIn(), c.open()]);
    expect(c.snapshot!.currentCheckIns, hasLength(1));
    expect(c.home!.dayNumber, 2);
    expect(c.home!.checkedInToday, isTrue);
  });

  group('clips', () {
    late Directory tmp;
    late ClipFiles files;

    File makeFile(String name) {
      final f = File('${tmp.path}/$name')..writeAsBytesSync([1, 2, 3]);
      return f;
    }

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('ctrlclips');
      files = ClipFiles(tmp);
      c = StickController(
        repo: repo,
        clock: () => now,
        reminders: sink,
        clipFiles: files,
      );
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    test('addClip stores the clip on the current day', () async {
      await setup();
      final f = makeFile('a.m4a');
      await c.addClip(ClipType.voice, f.path, 4000);
      final clip = c.snapshot!.clips.single;
      expect(clip.dayNumber, 1);
      expect(clip.durationMs, 4000);
      expect(clip.recordedAt, now);
    });

    test('clip rows store paths relative to the clip root', () async {
      await setup();
      final path = files.newPath(ClipType.voice, now);
      File(path).writeAsBytesSync([1]);
      await c.addClip(ClipType.voice, path, 4000);
      final stored = (await repo.allClips()).single;
      expect(stored.path, 'clips/${now.millisecondsSinceEpoch}.m4a');
      expect(stored.attempt, 1);
      // The app still sees the absolute path.
      expect(c.snapshot!.clips.single.path, path);
    });

    test('open drops clip rows whose file is missing', () async {
      await setup();
      final keep = files.newPath(ClipType.voice, now);
      final gone = files.newPath(
        ClipType.voice,
        now.add(const Duration(seconds: 1)),
      );
      File(keep).writeAsBytesSync([1]);
      File(gone).writeAsBytesSync([1]);
      await c.addClip(ClipType.voice, keep, 4000);
      await c.addClip(ClipType.voice, gone, 4000);
      File(gone).deleteSync();
      await c.open();
      expect(c.snapshot!.clips.map((x) => x.path), [keep]);
      expect(await repo.allClips(), hasLength(1));
    });

    test('first open deletes clip files that have no row', () async {
      await setup();
      final tracked = files.newPath(ClipType.voice, now);
      final orphan = files.newPath(
        ClipType.voice,
        now.add(const Duration(seconds: 1)),
      );
      File(tracked).writeAsBytesSync([1]);
      File(orphan).writeAsBytesSync([1]);
      await c.addClip(ClipType.voice, tracked, 4000);
      // A fresh controller is a cold start.
      final cold = StickController(
        repo: repo,
        clock: () => now,
        reminders: sink,
        clipFiles: files,
      );
      await cold.open();
      expect(File(orphan).existsSync(), isFalse);
      expect(File(tracked).existsSync(), isTrue);
      expect(cold.snapshot!.clips, hasLength(1));
    });

    test('later opens leave unsaved recordings alone', () async {
      await setup();
      await c.open(); // first open
      final pending = files.newPath(ClipType.voice, now);
      File(pending).writeAsBytesSync([1]); // still in the record screen
      await c.open(); // app resumed
      expect(File(pending).existsSync(), isTrue);
    });

    test('deleteClip removes the row and the file', () async {
      await setup();
      final f = makeFile('a.m4a');
      await c.addClip(ClipType.voice, f.path, 4000);
      await c.deleteClip(c.snapshot!.clips.single.id);
      expect(c.snapshot!.clips, isEmpty);
      expect(f.existsSync(), isFalse);
    });

    test('replaceHabit keeps the clips (rows and files) on the new habit, '
        'or deletes them', () async {
      await setup();
      await c.createHabit(name: 'Read', why: 'b', reminderMinutes: 1200);
      final f = makeFile('a.m4a');
      expect(c.snapshot!.habit.name, 'Walk'); // the usable one (free)
      await c.addClip(ClipType.voice, f.path, 4000);
      await c.replaceHabit(
        1,
        keepClips: true,
        name: 'Draw',
        why: 'c',
        reminderMinutes: 600,
      );
      expect(c.snapshot!.habit.name, 'Draw');
      expect(c.snapshot!.clips.single.path, f.path);
      expect(f.existsSync(), isTrue);
      await c.replaceHabit(
        c.selectedHabitId!,
        keepClips: false,
        name: 'Paint',
        why: 'd',
        reminderMinutes: 600,
      );
      expect(c.snapshot!.clips, isEmpty);
      expect(f.existsSync(), isFalse);
    });

    test('freshStart deletes clip files unless keepClips', () async {
      await setup();
      final f = makeFile('a.m4a');
      await c.addClip(ClipType.voice, f.path, 4000);
      await c.freshStart(keepClips: true);
      expect(f.existsSync(), isTrue);
      await setup();
      await c.freshStart(keepClips: false);
      // keepClips kept the row, so the second wipe deletes it and the file.
      expect(f.existsSync(), isFalse);
    });
  });

  group('Pro access', () {
    late StickController pc;
    setUp(() {
      pc = StickController(
        repo: repo,
        clock: () => now,
        reminders: sink,
        allPro: false,
      );
    });

    Future<void> two() async {
      await pc.open();
      await pc.createHabit(name: 'Walk', why: 'a', reminderMinutes: 1140);
      now = now.add(const Duration(days: 1));
      await pc.createHabit(name: 'Read', why: 'b', reminderMinutes: 1200);
    }

    test('recordOwned with nothing after Pro makes extra habits read-only and '
        'stops their reminders', () async {
      await two();
      await pc.recordOwned(const OwnedPurchases(lifetime: true));
      expect(pc.entitlement.source, ProSource.lifetime);
      expect(pc.usableHabitIds.length, 2);
      expect(sink.last.length, 2);

      await pc.recordOwned(const OwnedPurchases());
      expect(pc.entitlement.isPro, isFalse);
      final first = pc.habits.first.id;
      expect(pc.usableHabitIds, {first});
      expect(pc.canCheckIn(first), isTrue);
      expect(pc.canCheckIn(pc.habits.last.id), isFalse);
      expect(sink.last.map((s) => s.habit.id), [first]);
    });

    test('a failed query (no recordOwned call) keeps stored Pro', () async {
      await two();
      await pc.recordOwned(const OwnedPurchases(lifetime: true));
      now = now.add(const Duration(days: 30));
      await pc.open();
      expect(pc.entitlement.source, ProSource.lifetime);
      expect(pc.usableHabitIds.length, 2);
    });

    test('a subscriber is free after 8 days without a check', () async {
      await two();
      await pc.recordOwned(const OwnedPurchases(subscription: ProPlan.monthly));
      now = now.add(const Duration(days: 8));
      expect(pc.entitlement.isPro, isFalse);
    });

    test('allPro makes the controller Pro', () async {
      final t = StickController(
        repo: repo,
        clock: () => now,
        reminders: sink,
        allPro: true,
      );
      await t.open();
      expect(t.entitlement.source, ProSource.tester);
    });

    test('checkIn on a read-only habit does nothing', () async {
      await two();
      await pc.recordOwned(const OwnedPurchases());
      final other = pc.habits.last.id;
      await pc.selectHabit(other);
      expect(pc.selectedHabitId, other);
      final before = pc.snapshot!.currentCheckIns.length;
      await pc.checkIn();
      expect(pc.snapshot!.currentCheckIns.length, before);
    });

    test('setFreeHabit moves the usable habit', () async {
      await two();
      await pc.recordOwned(const OwnedPurchases());
      final last = pc.habits.last.id;
      await pc.setFreeHabit(last);
      expect(pc.usableHabitIds, {last});
      expect(sink.last.map((s) => s.habit.id), [last]);
    });

    test('after Pro ends, open selects the usable habit, not the stored '
        'read-only one', () async {
      await two();
      await pc.recordOwned(const OwnedPurchases(lifetime: true));
      // Read (newest) is selected by createHabit.
      expect(pc.selectedHabitId, pc.habits.last.id);
      await pc.recordOwned(const OwnedPurchases());
      expect(pc.selectedHabitId, pc.habits.first.id);
      await pc.open();
      expect(pc.selectedHabitId, pc.habits.first.id);
    });

    test(
      'an explicitly selected read-only habit stays selected to view',
      () async {
        await two();
        await pc.recordOwned(const OwnedPurchases());
        final other = pc.habits.last.id;
        await pc.selectHabit(other);
        expect(pc.selectedHabitId, other);
        expect(pc.isReadOnly(other), isTrue);
        expect(pc.isReadOnly(pc.habits.first.id), isFalse);
        await pc.open();
        expect(pc.selectedHabitId, other);
      },
    );

    test('pickBackUp, resetAttempt, updateHabit and addClip do nothing on a '
        'read-only habit', () async {
      await two();
      await pc.recordOwned(const OwnedPurchases());
      final other = pc.habits.last.id;
      await pc.selectHabit(other);
      now = now.add(const Duration(days: 10));
      await pc.open();
      await pc.selectHabit(other);
      expect(pc.home!.paused, isTrue);
      await pc.pickBackUp();
      expect(pc.home!.paused, isTrue);
      await pc.resetAttempt();
      expect(pc.home!.attemptNumber, 1);
      await pc.updateHabit(name: 'X', why: 'y', reminderMinutes: 1);
      expect(pc.snapshot!.habit.name, 'Read');
      await expectLater(
        pc.addClip(ClipType.voice, '/tmp/x.m4a', 1000),
        throwsStateError,
      );
      expect(pc.snapshot!.clips, isEmpty);
    });

    test('a free user restoring an older habit keeps the current one usable; '
        'Use this habit for free swaps', () async {
      await two();
      await pc.recordOwned(const OwnedPurchases());
      final a = pc.habits.first.id; // older
      final b = pc.habits.last.id;
      await pc.setArchived(a, true);
      expect(pc.usableHabitIds, {b});
      await pc.setArchived(a, false);
      expect(pc.homes.keys.toSet(), {a, b});
      expect(pc.usableHabitIds, {b});
      expect(pc.isReadOnly(a), isTrue);
      expect(pc.selectedHabitId, b);
      expect(sink.last.map((s) => s.habit.id), [b]);
      // Archiving the usable habit used the one free switch.
      await pc.setFreeHabit(a);
      expect(pc.usableHabitIds, {b});
      expect(pc.isReadOnly(a), isTrue);
    });

    group('one free switch', () {
      Future<void> free() async {
        await two();
        await pc.recordOwned(const OwnedPurchases());
      }

      test(
        'a free user with 2 habits can switch once, then it is refused',
        () async {
          await free();
          final a = pc.habits.first.id;
          final b = pc.habits.last.id;
          expect(pc.canSwitchFreeHabit, isTrue);
          await pc.setFreeHabit(b);
          expect(pc.usableHabitIds, {b});
          expect(pc.canSwitchFreeHabit, isFalse);
          await pc.setFreeHabit(a);
          expect(pc.usableHabitIds, {b});
        },
      );

      test('Pro or a single habit cannot switch', () async {
        await pc.open();
        await pc.createHabit(name: 'Walk', why: 'a', reminderMinutes: 1140);
        expect(pc.canSwitchFreeHabit, isFalse); // one habit
        now = now.add(const Duration(days: 1));
        await pc.createHabit(name: 'Read', why: 'b', reminderMinutes: 1200);
        await pc.recordOwned(const OwnedPurchases(lifetime: true));
        expect(pc.canSwitchFreeHabit, isFalse); // Pro
        await pc.recordOwned(const OwnedPurchases());
        expect(pc.canSwitchFreeHabit, isTrue);
      });

      test('archiving the usable habit before the switch is allowed and '
          'uses it', () async {
        await free();
        final a = pc.habits.first.id;
        final b = pc.habits.last.id;
        expect(pc.canArchive(a), isTrue);
        await pc.setArchived(a, true);
        expect(pc.habits.firstWhere((h) => h.id == a).archived, isTrue);
        expect(pc.usableHabitIds, {b});
        await pc.setArchived(a, false);
        expect(pc.canSwitchFreeHabit, isFalse);
      });

      test('archiving the usable habit after the switch is blocked; a '
          'read-only one is fine', () async {
        await free();
        final a = pc.habits.first.id;
        final b = pc.habits.last.id;
        await pc.setFreeHabit(b);
        expect(pc.canArchive(b), isFalse);
        await pc.setArchived(b, true);
        expect(pc.habits.firstWhere((h) => h.id == b).archived, isFalse);
        expect(pc.usableHabitIds, {b});
        expect(pc.canArchive(a), isTrue);
        await pc.setArchived(a, true);
        expect(pc.habits.firstWhere((h) => h.id == a).archived, isTrue);
      });

      test('restoring an archived habit does not use the switch', () async {
        await free();
        final a = pc.habits.first.id;
        final b = pc.habits.last.id;
        await pc.setArchived(b, true);
        // archiving the read-only b is not a switch
        expect(pc.canSwitchFreeHabit, isFalse); // one live habit left
        await pc.setArchived(b, false);
        expect(pc.usableHabitIds, {a});
        expect(pc.canSwitchFreeHabit, isTrue);
      });

      test('replacing the usable habit does not use the switch', () async {
        await free();
        final a = pc.habits.first.id;
        await pc.replaceHabit(
          a,
          keepClips: false,
          name: 'Run',
          why: 'c',
          reminderMinutes: 600,
        );
        expect(pc.canSwitchFreeHabit, isTrue);
      });

      test('Pro again gives the switch back', () async {
        await free();
        await pc.setFreeHabit(pc.habits.last.id);
        expect(pc.canSwitchFreeHabit, isFalse);
        await pc.recordOwned(const OwnedPurchases(lifetime: true));
        await pc.recordOwned(const OwnedPurchases());
        expect(pc.canSwitchFreeHabit, isTrue);
      });
    });

    test(
      'a free user replacing the usable habit keeps the new one usable',
      () async {
        await two();
        final walk = pc.habits.first.id; // the oldest: usable by fallback
        final read = pc.habits.last.id;
        expect(pc.usableHabitIds, {walk});
        await pc.replaceHabit(
          walk,
          keepClips: false,
          name: 'Run',
          why: 'c',
          reminderMinutes: 600,
        );
        final run = pc.selectedHabitId!;
        expect(pc.habits.map((h) => h.name), ['Run', 'Read']);
        expect(pc.usableHabitIds, {run});
        expect(pc.canCheckIn(read), isFalse);
        expect(sink.last.map((s) => s.habit.id), [run]);
      },
    );

    test('replaceHabit skips the Pro gate: free users can start one of two '
        'habits over', () async {
      await two();
      final read = pc.habits.last.id;
      await pc.replaceHabit(
        read,
        keepClips: false,
        name: 'Draw',
        why: 'c',
        reminderMinutes: 600,
      );
      expect(pc.habits.map((h) => h.name), ['Walk', 'Draw']);
    });

    test('free users can archive; the other habit becomes usable', () async {
      await two();
      await pc.recordOwned(const OwnedPurchases());
      final first = pc.habits.first.id;
      final other = pc.habits.last.id;
      await pc.setArchived(first, true);
      expect(pc.usableHabitIds, {other});
      expect(pc.selectedHabitId, other);
      expect(sink.last.map((s) => s.habit.id), [other]);
    });
  });

  group('archive', () {
    test('archiving stops reminders and hides the habit from homes', () async {
      await setup();
      await second();
      await c.setArchived(1, true);
      expect(c.homes.keys, [2]);
      expect(c.habits.firstWhere((h) => h.id == 1).archived, isTrue);
      expect(sink.last.map((s) => s.habit.id), [2]);
      expect(c.remindedHabitIds, {2});
    });

    test('archiving the selected habit selects the next live one', () async {
      await setup();
      await second();
      await c.createHabit(name: 'Run', why: 'z', reminderMinutes: 600);
      await c.selectHabit(2);
      await c.setArchived(2, true);
      expect(c.selectedHabitId, 3);
      expect(c.snapshot!.habit.name, 'Run');
      // Survives a reopen.
      await c.open();
      expect(c.selectedHabitId, 3);
    });

    test(
      'archiving the last live habit (wrapping) selects the first',
      () async {
        await setup();
        await second();
        expect(c.selectedHabitId, 2);
        await c.setArchived(2, true);
        expect(c.selectedHabitId, 1);
        expect(c.needsSetup, isFalse);
      },
    );

    test('the last live habit cannot be archived', () async {
      await setup();
      await c.setArchived(1, true);
      expect(c.habits.single.archived, isFalse);
      expect(c.homes.keys, [1]);
      expect(c.selectedHabitId, 1);
    });

    test('restore brings the habit and its reminders back', () async {
      await setup();
      await second();
      await c.setArchived(1, true);
      await c.setArchived(1, false);
      expect(c.homes.keys, [1, 2]);
      expect(sink.last.map((s) => s.habit.id), [1, 2]);
      expect(c.selectedHabitId, 2);
    });

    test('archived habits keep a snapshot for the history', () async {
      await setup();
      await c.checkIn();
      await second();
      await c.setArchived(1, true);
      expect(c.snapshotOf(1)!.allCheckIns, hasLength(1));
      expect(c.snapshotOf(2)!.habit.name, 'Read');
      expect(c.snapshotOf(99), isNull);
    });
  });

  test('markDayFourteenSeen stores it on the selected habit', () async {
    await setup();
    expect(c.snapshot!.habit.dayFourteenShown, false);
    await c.markDayFourteenSeen();
    expect(c.snapshot!.habit.dayFourteenShown, true);
    final id = c.snapshot!.habit.id;
    expect((await repo.load(id))!.habit.dayFourteenShown, true);
  });

  test('setShareUsage persists across reopen', () async {
    await c.open();
    await setup();
    expect(c.shareUsage, isTrue);
    await c.setShareUsage(false);
    expect(c.shareUsage, isFalse);

    final c2 = StickController(
      repo: repo,
      clock: () => now,
      reminders: sink,
      allPro: true,
    );
    await c2.open();
    expect(c2.shareUsage, isFalse);
  });

  group('analytics', () {
    test(
      'stored shareUsage=false does not set up PostHog or send anything',
      () async {
        await repo.setFlags(
          const Flags(homeStyle: HomeStyle.bigNumber, shareUsage: false),
        );
        final fake = FakeAnalytics();
        final ac = StickController(
          repo: repo,
          clock: () => now,
          reminders: sink,
          analytics: fake,
          allPro: true,
        );
        await ac.open();
        expect(fake.setUpCount, 0);
        expect(fake.enabled, anyOf(isFalse, isNull));

        await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
        await ac.checkIn();
        await ac.setHomeStyle(HomeStyle.road);
        expect(fake.events, isEmpty);
        expect(fake.superProps, isEmpty);
      },
    );

    test(
      'stored shareUsage=true starts analytics once across repeated opens',
      () async {
        final fake = FakeAnalytics();
        final ac = StickController(
          repo: repo,
          clock: () => now,
          reminders: sink,
          analytics: fake,
          allPro: true,
        );
        await ac.open();
        expect(fake.setUpCount, 1);
        expect(fake.enabled, isTrue);

        await ac.open();
        expect(fake.setUpCount, 1);
      },
    );

    test(
      'setShareUsage toggles analytics and only tracks turning on',
      () async {
        final fake = FakeAnalytics();
        final ac = StickController(
          repo: repo,
          clock: () => now,
          reminders: sink,
          analytics: fake,
          allPro: true,
        );
        await ac.open();
        await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
        fake.events.clear();

        await ac.setShareUsage(false);
        expect(fake.enabled, isFalse);
        expect(fake.events, isEmpty);

        await ac.setShareUsage(true);
        expect(fake.enabled, isTrue);
        expect(fake.events.last, settingChanged(SettingName.shareUsage, true));
      },
    );

    test('open sets expected super props', () async {
      final fake = FakeAnalytics();
      final ac = StickController(
        repo: repo,
        clock: () => now,
        reminders: sink,
        analytics: fake,
        appVersion: '1.2.3',
        allPro: true,
      );
      await ac.open();
      expect(fake.superProps.keys.toSet(), {
        'app_version',
        'is_pro',
        'habit_count',
        'home_style',
        'check_in_mode',
        'widget_kinds',
      });
      expect(fake.superProps['app_version'], '1.2.3');
      expect(fake.superProps['is_pro'], isTrue);
      expect(fake.superProps['habit_count'], 0);
      expect(fake.superProps['home_style'], 'bigNumber');
      expect(fake.superProps['check_in_mode'], 'slide');
      expect(fake.superProps['widget_kinds'], isEmpty);
    });

    test('a throwing analytics track does not fail the operation', () async {
      await repo.setFlags(
        const Flags(homeStyle: HomeStyle.bigNumber, shareUsage: false),
      );
      final fake = FakeAnalytics(throwOnTrack: true);
      final ac = StickController(
        repo: repo,
        clock: () => now,
        reminders: sink,
        analytics: fake,
        allPro: true,
      );
      await ac.open();
      await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      await ac.setShareUsage(true);
      expect(ac.shareUsage, isTrue);
      expect(fake.enabled, isTrue);
    });

    test(
      'widget_kinds are sorted from WidgetSink and cached for refresh',
      () async {
        final fake = FakeAnalytics();
        final ac = StickController(
          repo: repo,
          clock: () => now,
          reminders: sink,
          widgets: const _KindsWidgetSink(['week', 'compact']),
          analytics: fake,
          allPro: true,
        );
        await ac.open();
        expect(fake.superProps['widget_kinds'], ['compact', 'week']);
        await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
        expect(fake.superProps['widget_kinds'], ['compact', 'week']);
        expect(fake.superProps['habit_count'], 1);
      },
    );

    test('public track respects shareUsage', () async {
      await repo.setFlags(
        const Flags(homeStyle: HomeStyle.bigNumber, shareUsage: false),
      );
      final fake = FakeAnalytics();
      final ac = StickController(
        repo: repo,
        clock: () => now,
        reminders: sink,
        analytics: fake,
        allPro: true,
      );
      await ac.open();
      ac.track(timerUsed(completed: true));
      expect(fake.events, isEmpty);

      await ac.setShareUsage(true);
      ac.track(timerUsed(completed: true));
      expect(fake.events.last, timerUsed(completed: true));
    });

    void expectSafeEvents(FakeAnalytics fake) {
      for (final e in fake.events) {
        expect(propsAreSafe(e.props), isTrue, reason: 'Unsafe event: $e');
      }
    }

    StickController makeAc(FakeAnalytics fake, {ClipFiles? clipFiles}) =>
        StickController(
          repo: repo,
          clock: () => now,
          reminders: sink,
          clipFiles: clipFiles,
          analytics: fake,
          allPro: true,
        );

    test(
      'createHabit and replaceHabit track habit_created without user text',
      () async {
        final fake = FakeAnalytics();
        final ac = makeAc(fake);
        await ac.open();

        await ac.createHabit(
          name: 'Walk outside',
          why: 'Fresh air',
          reminderMinutes: 480,
          templateId: 'walk',
          quizQuitDay: QuitDayAnswer.day3,
        );
        expect(fake.events, [
          habitCreated(
            templateId: 'walk',
            quizQuitDay: QuitDayAnswer.day3,
            reminderMinutes: 480,
            shortFlow: false,
          ),
        ]);
        expect(fake.events.single.props, {
          'template': 'walk',
          'quiz_quit_day': 'day3',
          'reminder_hour': 8,
          'short_flow': false,
        });

        fake.events.clear();
        await ac.createHabit(
          name: 'Go to the gym',
          why: 'Stronger',
          reminderMinutes: 1140,
          templateId: null,
        );
        expect(fake.events, hasLength(1));
        expect(fake.events.single.props['template'], 'custom');
        for (final v in fake.events.single.props.values) {
          expect(v.toString(), isNot(contains('Go to the gym')));
        }

        final id = ac.selectedHabitId!;
        fake.events.clear();
        await ac.replaceHabit(
          id,
          keepClips: false,
          name: 'Read',
          why: 'Calm',
          reminderMinutes: 600,
          templateId: 'read',
          shortFlow: true,
        );
        expect(fake.events, [
          habitCreated(
            templateId: 'read',
            reminderMinutes: 600,
            shortFlow: true,
          ),
        ]);
        expectSafeEvents(fake);
      },
    );

    test(
      'checkIn tracks checked_in and rescue_action when in rescue',
      () async {
        final fake = FakeAnalytics();
        final ac = makeAc(fake);
        await ac.open();
        await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
        await ac.checkIn(); // day 1

        now = DateTime(2026, 11, 21, 12);
        await ac.open();
        fake.events.clear();
        await ac.checkIn(); // day 2, attempt 1, no rescue
        expect(fake.events, [checkedIn(day: 2, attempt: 1)]);

        // Day 3 hits default quitTarget=3 -> RescueReason.quitDay.
        now = DateTime(2026, 11, 22, 12);
        await ac.open();
        expect(ac.home!.rescue, RescueReason.quitDay);
        fake.events.clear();
        await ac.checkIn();
        expect(fake.events, [
          checkedIn(day: 3, attempt: 1),
          rescueAction(RescueActionKind.checkIn, day: 3),
        ]);
        expectSafeEvents(fake);
      },
    );

    test('pickBackUp and resetAttempt track rescue_action', () async {
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      await ac.checkIn(); // day 1

      now = DateTime(2026, 11, 23, 12); // missed 2 days -> paused on day 2
      await ac.open();
      final dayBefore = ac.home!.dayNumber;
      fake.events.clear();
      await ac.pickBackUp();
      expect(fake.events, [
        rescueAction(RescueActionKind.pickBackUp, day: dayBefore),
      ]);

      fake.events.clear();
      await ac.resetAttempt();
      expect(fake.events, [
        rescueAction(RescueActionKind.reset, day: dayBefore),
      ]);
      expectSafeEvents(fake);
    });

    test('freshStart tracks fresh_start with day reached', () async {
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      await ac.checkIn(); // day 1 -> now dayNumber is 2
      final dayReached = ac.home!.dayNumber;
      fake.events.clear();

      await ac.freshStart(keepClips: true);
      expect(fake.events, [
        freshStart(keepClips: true, dayReached: dayReached),
      ]);
      expectSafeEvents(fake);
    });

    test('addClip tracks clip_recorded after saving', () async {
      final tmp = Directory.systemTemp.createTempSync('ctrlclips_analytics');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final files = ClipFiles(tmp);
      final fake = FakeAnalytics();
      final ac = makeAc(fake, clipFiles: files);
      await ac.open();
      await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      final path = files.newPath(ClipType.voice, now);
      File(path).writeAsBytesSync([1, 2, 3]);
      fake.events.clear();

      await ac.addClip(ClipType.voice, path, 4600);
      expect(fake.events, [clipRecorded(ClipType.voice, durationMs: 4600)]);
      expect(fake.events.single.props, {'type': 'voice', 'duration_s': 5});
      expectSafeEvents(fake);
    });

    test('open tracks quit_day_learned when recording first miss', () async {
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      await ac.checkIn(); // day 1 done -> next is day 2

      now = DateTime(2026, 11, 24, 12); // paused -> records first miss day 2
      fake.events.clear();
      await ac.open();
      expect(fake.events, contains(quitDayLearned(2)));
      expectSafeEvents(fake);
    });

    test(
      'open tracks rescue_shown once per habit per day in afterMiss rescue',
      () async {
        final fake = FakeAnalytics();
        final ac = makeAc(fake);
        await ac.open();
        await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
        await ac.checkIn(); // day 1

        now = DateTime(2026, 11, 23, 12); // paused
        await ac.open();
        await ac.pickBackUp(); // now RescueReason.afterMiss on 2026-11-23
        expect(ac.home!.rescue, RescueReason.afterMiss);

        final ac2 = makeAc(fake);
        fake.events.clear();
        await ac2.open();
        await ac2.open();
        final shown = fake.events
            .where((e) => e.name == 'rescue_shown')
            .toList();
        expect(shown, [
          rescueShown(RescueReason.afterMiss, day: 2, attempt: 1),
        ]);

        // Two days later without a check-in -> paused -> new day key sends another.
        now = DateTime(2026, 11, 25, 12);
        fake.events.clear();
        await ac2.open();
        expect(fake.events.where((e) => e.name == 'rescue_shown'), [
          rescueShown(RescueReason.paused, day: 2, attempt: 1),
        ]);
        expectSafeEvents(fake);
      },
    );

    test('markWallSeen and markDayFourteenSeen track milestones', () async {
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      fake.events.clear();

      await ac.markWallSeen();
      await ac.markDayFourteenSeen();
      expect(fake.events, [wallPassed(3), dayFourteenReached(1)]);
      expectSafeEvents(fake);
    });

    test('setHomeStyle, setCheckInMode, and updateHabit track setting_changed only on change', () async {
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      fake.events.clear();

      await ac.setHomeStyle(HomeStyle.road);
      await ac.setHomeStyle(HomeStyle.road);
      expect(fake.events, [
        settingChanged(SettingName.homeStyle, HomeStyle.road),
      ]);

      fake.events.clear();
      await ac.setCheckInMode(CheckInMode.tap);
      await ac.setCheckInMode(CheckInMode.tap);
      expect(fake.events, [
        settingChanged(SettingName.checkInMode, CheckInMode.tap),
      ]);

      fake.events.clear();
      await ac.updateHabit(name: 'Walk', why: 'x', reminderMinutes: 480);
      await ac.updateHabit(name: 'Walk more', why: 'y', reminderMinutes: 480);
      expect(fake.events, [settingChanged(SettingName.reminderTime, 8)]);
      expectSafeEvents(fake);
    });

    test(
      'requestNotificationPermission tracks notification_permission',
      () async {
        final fake = FakeAnalytics();
        final ac = makeAc(fake);
        await ac.open();
        sink.permission = true;
        expect(await ac.requestNotificationPermission(), isTrue);
        expect(fake.events, [notificationPermission(granted: true)]);

        fake.events.clear();
        sink.permission = false;
        expect(await ac.requestNotificationPermission(), isFalse);
        expect(fake.events, [notificationPermission(granted: false)]);
        expectSafeEvents(fake);
      },
    );

    test('shareUsage=false suppresses all habit and setting events', () async {
      await repo.setFlags(
        const Flags(homeStyle: HomeStyle.bigNumber, shareUsage: false),
      );
      final tmp = Directory.systemTemp.createTempSync('ctrlclips_off');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final files = ClipFiles(tmp);
      final fake = FakeAnalytics();
      final ac = makeAc(fake, clipFiles: files);
      await ac.open();
      await ac.requestNotificationPermission();
      await ac.createHabit(
        name: 'Walk',
        why: 'x',
        reminderMinutes: 480,
        templateId: 'walk',
      );
      await ac.checkIn();
      now = DateTime(2026, 11, 21, 12);
      await ac.open();
      await ac.checkIn();
      now = DateTime(2026, 11, 24, 12);
      await ac.open(); // firstMiss + rescue
      await ac.pickBackUp();
      await ac.resetAttempt();
      final path = files.newPath(ClipType.voice, now);
      File(path).writeAsBytesSync([1]);
      await ac.addClip(ClipType.voice, path, 4600);
      await ac.markWallSeen();
      await ac.markDayFourteenSeen();
      await ac.setHomeStyle(HomeStyle.road);
      await ac.setCheckInMode(CheckInMode.tap);
      await ac.updateHabit(name: 'Walk', why: 'y', reminderMinutes: 600);
      await ac.freshStart(keepClips: false);
      expect(fake.events, isEmpty);
    });

    test(
      'FakeAnalytics(throwOnTrack: true) lets checkIn complete and persist',
      () async {
        final fake = FakeAnalytics(throwOnTrack: true);
        final ac = makeAc(fake);
        await ac.open();
        await ac.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
        await ac.checkIn();
        expect(ac.home!.checkedInToday, isTrue);
        expect(ac.snapshot!.currentCheckIns, hasLength(1));
      },
    );

    test('saves id after start', () async {
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      expect(ac.usageId, 'id-1');
      expect((await repo.flags()).analyticsId, 'id-1');
    });

    test('saves id after enable', () async {
      await repo.setFlags(
        const Flags(homeStyle: HomeStyle.bigNumber, shareUsage: false),
      );
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      expect(ac.usageId, isNull);

      await ac.setShareUsage(true);
      expect(ac.usageId, 'id-1');
      expect((await repo.flags()).analyticsId, 'id-1');
    });

    test('id survives turning sharing off', () async {
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      expect(ac.usageId, 'id-1');

      await ac.setShareUsage(false);
      expect(ac.usageId, 'id-1');
      expect((await repo.flags()).analyticsId, 'id-1');
    });

    test('request while on resets now', () async {
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      expect(ac.usageId, 'id-1');

      await ac.usageDeletionRequested();
      expect(fake.resetCount, 1);
      expect(ac.usageId, 'id-2');
      final flags = await repo.flags();
      expect(flags.analyticsId, 'id-2');
      expect(flags.analyticsResetPending, isFalse);
    });

    test('pending reset runs on next enable', () async {
      await repo.setFlags(
        const Flags(
          homeStyle: HomeStyle.bigNumber,
          shareUsage: false,
          analyticsId: 'id-1',
        ),
      );
      final fake = FakeAnalytics();
      final ac = makeAc(fake);
      await ac.open();
      expect(ac.usageId, 'id-1');

      await ac.usageDeletionRequested();
      expect(ac.usageId, isNull);
      expect((await repo.flags()).analyticsResetPending, isTrue);
      expect(fake.resetCount, 0);

      await ac.setShareUsage(true);
      expect(fake.resetCount, 1);
      expect(ac.usageId, 'id-2');
      final flags = await repo.flags();
      expect(flags.analyticsId, 'id-2');
      expect(flags.analyticsResetPending, isFalse);
    });

    test('analytics errors keep pending', () async {
      final fake = FakeAnalytics(throwOnId: true);
      final ac = makeAc(fake);
      await ac.open();

      await ac.usageDeletionRequested();
      expect(ac.usageId, isNull);
      expect((await repo.flags()).analyticsResetPending, isTrue);
    });
  });
}

class _KindsWidgetSink extends NoopWidgetSink {
  const _KindsWidgetSink(this.kinds);
  final List<String> kinds;

  @override
  Future<List<String>> installedKinds() async => kinds;
}
