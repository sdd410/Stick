import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/app.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/controller/stick_scope.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/lifecycle.dart';
import 'package:stick/services/clip_files.dart';
import 'package:stick/services/clip_recorder.dart';
import 'package:stick/ui/history/heat_map_screen.dart';
import 'package:stick/ui/replay/clip_player.dart';
import 'package:stick/ui/replay/replay_screen.dart';

import 'support/home_helpers.dart';

class _Sink implements ReminderSink {
  @override
  Future<void> reschedule(List<Snapshot> habits, DateTime now) async {}
  @override
  Future<bool> requestPermission() async => true;
}

class _Player implements ClipPlayer {
  @override
  Future<void> load(Clip c) async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Stream<void> get completed => const Stream.empty();
  @override
  ValueListenable<ClipProgress> get progress =>
      ValueNotifier(const ClipProgress());
  @override
  Widget view() => const Text('playing');
  @override
  Future<void> dispose() async {}
}

class _Recorder implements ClipRecorder {
  @override
  Future<PermissionResult> ensurePermission(ClipType t) async =>
      PermissionResult.granted;
  @override
  Future<PermissionResult> permissionStatus(ClipType t) async =>
      PermissionResult.granted;
  @override
  Future<void> prepare(ClipType t) async {}
  @override
  Future<void> start(ClipType t, String path) async {}
  @override
  Future<RecordedClip?> stop() async => null;
  @override
  Stream<Duration> get elapsed => const Stream.empty();
  @override
  Stream<double> get level => const Stream.empty();
  @override
  Widget buildPreview(BuildContext context) => const SizedBox.shrink();
  @override
  Future<void> release() async {}
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  late Directory tmp;
  late DateTime now;
  late StickController c;

  setUp(() {
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    tmp = Directory.systemTemp.createTempSync('e2e');
    now = DateTime(2026, 11, 20, 12);
    c = StickController(
      repo: StickRepository(db),
      clock: () => now,
      reminders: _Sink(),
      clipFiles: ClipFiles(tmp),
    );
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  /// Lets real async work (sqlite, file IO) finish, then settles animations.
  Future<void> settle(WidgetTester t) async {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await t.pumpAndSettle();
  }

  /// Moves the fake clock and re-opens, like returning to the app that day.
  Future<void> goTo(WidgetTester t, DateTime when) async {
    now = when;
    await t.runAsync(c.open);
    await t.pumpAndSettle();
  }

  Future<void> checkIn(WidgetTester t) async {
    await slideToCheckIn(t);
    await settle(t);
  }

  testWidgets('setup, a streak, a gap, a restart and the learned quit day', (
    t,
  ) async {
    await t.runAsync(c.open);
    await t.pumpWidget(StickScope(controller: c, child: const StickApp()));

    // Setup.
    expect(find.text('Built for the day you quit.'), findsOneWidget);
    Future<void> tapText(String text) async {
      await t.tap(find.text(text).last);
      await t.pumpAndSettle();
    }

    await tapText('Start');
    await tapText('Skip');
    await tapText('Skip');
    await tapText('Walk');
    await t.enterText(find.byKey(const Key('habit-tiny')), '');
    await tapText('Continue');
    await t.enterText(find.byType(TextField), 'Head clear');
    await tapText('Continue');
    await tapText('Continue');
    await settle(t);
    await tapText('Got it');
    await tapText('I promise');
    await settle(t);
    expect(find.text('Attempt 1 · Day 1'), findsOneWidget);

    // Three days in a row.
    await checkIn(t);
    expect(find.text('Done for today ✓'), findsOneWidget);
    await goTo(t, DateTime(2026, 11, 21, 12));
    await checkIn(t);
    await goTo(t, DateTime(2026, 11, 22, 12));
    expect(find.text('Attempt 1 · Day 3'), findsOneWidget);
    expect(find.text('Just do this. Get to day 4.'), findsOneWidget);
    await checkIn(t);

    // The wall screen opens once (day 3 is the generic wall here).
    expect(find.text('Day 4.'), findsOneWidget);
    expect(find.text('Most people quit by day 3.'), findsOneWidget);
    await t.tap(find.text('Keep going'));
    await t.pumpAndSettle();
    expect(find.text('Attempt 1 · Day 4'), findsOneWidget);

    // Skip two days: paused, and the day it stopped on is learned once.
    await goTo(t, DateTime(2026, 11, 24, 12));
    expect(find.text('Pick it back up'), findsOneWidget);
    expect(c.snapshot!.current.firstMissDay, 4);
    await goTo(t, DateTime(2026, 11, 24, 13));
    expect(c.snapshot!.current.firstMissDay, 4);

    // Pick it back up: rescue, no guilt screen.
    await t.tap(find.text('Pick it back up'));
    await settle(t);
    expect(find.text('Just do this. Get to day 5.'), findsOneWidget);

    // Reset from Settings starts attempt 2 with the learned quit day.
    await t.tap(find.byIcon(Icons.settings_outlined));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Reset'), 200);
    await t.ensureVisible(find.text('Reset'));
    await t.pump();
    await t.tap(find.text('Reset'));
    await t.pumpAndSettle();
    await t.tap(find.text('Start new attempt'));
    await settle(t);
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Home'),
      ),
    );
    await t.pumpAndSettle();
    expect(c.home!.attemptNumber, 2);
    expect(c.home!.quitTarget, 4);
    expect(find.text('Attempt 2 · Day 1'), findsOneWidget);

    // Three good days, then the learned quit day shows the rescue.
    await checkIn(t);
    await goTo(t, DateTime(2026, 11, 25, 12));
    await checkIn(t);
    await goTo(t, DateTime(2026, 11, 26, 12));
    await checkIn(t);
    // Attempt 2's wall is its own quit day + 1, so day 4 is not celebrated.
    expect(find.text('Day 5.'), findsNothing);
    await goTo(t, DateTime(2026, 11, 27, 12));
    expect(
      find.text('Last time you stopped on Day 4. Today is Day 4.'),
      findsOneWidget,
    );
    expect(find.text('Just do this. Get to day 5.'), findsOneWidget);

    // Getting past its own wall (day 5) celebrates with the learned numbers.
    await checkIn(t);
    expect(find.text('Day 5.'), findsOneWidget);
    expect(find.text('Last time you stopped at day 4.'), findsOneWidget);
    await t.tap(find.text('Keep going'));
    await t.pumpAndSettle();
    expect(find.text('Day 5.'), findsNothing);
  });

  testWidgets('Pro: add a second habit, check in on both the same day, Pro '
      'ends, one stays usable', (t) async {
    c = StickController(
      repo: StickRepository(db),
      clock: () => now,
      reminders: _Sink(),
      clipFiles: ClipFiles(tmp),
      allPro: false,
    );
    await t.runAsync(() async {
      await c.open();
      await c.recordOwned(const OwnedPurchases(lifetime: true));
    });
    await t.pumpWidget(StickScope(controller: c, child: const StickApp()));
    Future<void> tapText(String text) async {
      await t.tap(find.text(text).last);
      await t.pumpAndSettle();
    }

    /// [short]: a habit next to others skips welcome, quiz and wall.
    Future<void> runSetup(
      String habit,
      String why, {
      bool short = false,
    }) async {
      if (!short) {
        await tapText('Start');
        await tapText('Skip');
        await tapText('Skip');
      }
      await tapText(habit);
      await tapText('Continue');
      await t.enterText(find.byType(TextField), why);
      await tapText('Continue');
      await tapText('Continue');
      await settle(t);
      if (!short) await tapText('Got it');
      await tapText('I promise');
      await settle(t);
    }

    await runSetup('Walk', 'Head clear');
    expect(find.text('Walk'), findsOneWidget);
    expect(find.byKey(const Key('habit-switcher')), findsNothing);

    // Settings → Add a habit: day 1 of Walk, so the nudge comes first.
    await t.tap(find.byIcon(Icons.settings_outlined));
    await t.pumpAndSettle();
    await tapText('Add a habit');
    expect(find.text("You're on day 1 of Walk."), findsOneWidget);
    await tapText('Add anyway');
    await runSetup('Read', 'Calm', short: true);

    // Back on Home with Read selected.
    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Attempt 1 · Day 1'), findsOneWidget);
    await checkIn(t);
    expect(find.text('Done for today ✓'), findsOneWidget);

    // Switch to Walk and check in there too.
    await t.tap(find.byKey(const Key('habit-switcher')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('habit-row-1')));
    await settle(t);
    expect(find.text('Walk'), findsOneWidget);
    expect(find.text('Slide when done'), findsOneWidget);
    await checkIn(t);
    expect(c.homes[1]!.checkedInToday, isTrue);
    expect(c.homes[2]!.checkedInToday, isTrue);

    // Pro ends: nothing is deleted, Walk (the oldest) stays usable.
    await t.runAsync(() => c.recordOwned(const OwnedPurchases()));
    await t.pumpAndSettle();
    expect(c.habits, hasLength(2));
    expect(c.usableHabitIds, {1});
    expect(find.text('Walk'), findsOneWidget);
    expect(find.text('Done for today ✓'), findsOneWidget);

    await t.tap(find.byKey(const Key('habit-switcher')));
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('habit-row-2')),
        matching: find.text('Read-only'),
      ),
      findsOneWidget,
    );
    await t.tap(find.byKey(const ValueKey('habit-row-2')));
    await settle(t);
    expect(
      find.text('Pro ended: renew to keep checking in on Read'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('slide-knob')), findsNothing);
  });

  testWidgets('a card-widget tap (stick://home) switches to Home', (t) async {
    await t.runAsync(() async {
      await c.open();
      await c.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
    });
    final clicks = StreamController<Uri?>();
    addTearDown(clicks.close);
    await t.pumpWidget(
      StickLifecycle(
        controller: c,
        files: ClipFiles(tmp),
        recorder: _Recorder(),
        launchPayload: () async => null,
        playerFactory: _Player.new,
        widgetClicks: clicks.stream,
      ),
    );
    await settle(t);
    int selected() =>
        t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
    await t.tap(find.byType(NavigationDestination).at(1));
    await settle(t);
    expect(selected(), 1);
    clicks.add(Uri.parse('stick://open'));
    await settle(t);
    expect(selected(), 1);
    clicks.add(Uri.parse('stick://home?habit=${c.selectedHabitId}'));
    await settle(t);
    expect(selected(), 0);
  });

  testWidgets('Pro: the week circles on Home open History for the habit', (
    t,
  ) async {
    final pro = StickController(
      repo: StickRepository(db),
      clock: () => now,
      reminders: _Sink(),
      allPro: true,
    );
    await t.runAsync(() async {
      await pro.open();
      await pro.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
      await pro.markTipsSeen();
    });
    await t.pumpWidget(StickScope(controller: pro, child: const StickApp()));
    await settle(t);
    await t.tap(find.text('History ›'));
    await settle(t);
    expect(find.byType(HeatMapScreen), findsOneWidget);
    expect(find.textContaining('Walk'), findsOneWidget);
  });

  group('launched by a reminder tap', () {
    Future<void> boot(WidgetTester t, String? payload) async {
      await t.runAsync(() async {
        await c.open();
        await c.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
        final files = ClipFiles(tmp);
        final path = files.newPath(ClipType.voice, now);
        File(path).writeAsBytesSync([1, 2, 3]);
        await c.addClip(ClipType.voice, path, 3000);
      });
      await t.pumpWidget(
        StickLifecycle(
          controller: c,
          files: ClipFiles(tmp),
          recorder: _Recorder(),
          launchPayload: () async => payload,
          playerFactory: _Player.new,
        ),
      );
      await settle(t);
    }

    testWidgets('payload replay opens the replay on a cold start', (t) async {
      await boot(t, 'replay');
      expect(find.byType(ReplayScreen), findsOneWidget);
    });

    testWidgets('a replay launch waits until the app has loaded', (t) async {
      await t.runAsync(() async {
        await c.open();
        await c.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
        final files = ClipFiles(tmp);
        final path = files.newPath(ClipType.voice, now);
        File(path).writeAsBytesSync([1, 2, 3]);
        await c.addClip(ClipType.voice, path, 3000);
      });
      // A fresh controller that is still loading when the app starts.
      final fresh = StickController(
        repo: StickRepository(db),
        clock: () => now,
        reminders: _Sink(),
        clipFiles: ClipFiles(tmp),
      );
      final ready = Completer<void>();
      await t.pumpWidget(
        StickLifecycle(
          controller: fresh,
          files: ClipFiles(tmp),
          recorder: _Recorder(),
          launchPayload: () async => 'replay',
          playerFactory: _Player.new,
          ready: ready.future,
        ),
      );
      await settle(t);
      expect(find.byType(ReplayScreen), findsNothing);
      await t.runAsync(() async {
        await fresh.open();
        ready.complete();
      });
      await settle(t);
      await settle(t);
      expect(find.byType(ReplayScreen), findsOneWidget);
    });

    testWidgets('replay:<id> selects that habit and plays its clips', (
      t,
    ) async {
      late int walk;
      late int read;
      await t.runAsync(() async {
        await c.open();
        final files = ClipFiles(tmp);
        await c.createHabit(name: 'Walk', why: 'x', reminderMinutes: 1140);
        walk = c.selectedHabitId!;
        final a = files.newPath(ClipType.voice, now);
        File(a).writeAsBytesSync([1]);
        await c.addClip(ClipType.voice, a, 3000);
        await c.createHabit(name: 'Read', why: 'y', reminderMinutes: 1200);
        read = c.selectedHabitId!;
        final b = files.newPath(
          ClipType.voice,
          now.add(const Duration(seconds: 1)),
        );
        File(b).writeAsBytesSync([2]);
        await c.addClip(ClipType.voice, b, 3000);
      });
      expect(c.selectedHabitId, read);
      final walkClips = c.snapshotOf(walk)!.clips;
      await t.pumpWidget(
        StickLifecycle(
          controller: c,
          files: ClipFiles(tmp),
          recorder: _Recorder(),
          launchPayload: () async => 'replay:$walk',
          playerFactory: _Player.new,
        ),
      );
      await settle(t);
      await settle(t);
      expect(c.selectedHabitId, walk);
      final replay = t.widget<ReplayScreen>(find.byType(ReplayScreen));
      expect(replay.clips.map((x) => x.id), walkClips.map((x) => x.id));
    });

    testWidgets('replay:<unknown id> plays the selected habit', (t) async {
      await boot(t, 'replay:99');
      expect(find.byType(ReplayScreen), findsOneWidget);
    });

    testWidgets('no payload stays on Home', (t) async {
      await boot(t, null);
      expect(find.byType(ReplayScreen), findsNothing);
      expect(find.text('Attempt 1 · Day 1'), findsOneWidget);
    });
  });
}
