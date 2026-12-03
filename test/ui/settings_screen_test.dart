import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/controller/stick_scope.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/analytics_events.dart';
import 'package:stick/domain/onboarding.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/services/clip_files.dart';
import 'package:stick/services/contact.dart';
import 'package:stick/theme.dart';
import 'package:stick/controller/pro_scope.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/domain/tiers.dart';
import 'package:stick/services/pro_service.dart';
import 'package:stick/ui/habits/archived_screen.dart';
import 'package:stick/ui/habits/nudge_screen.dart';
import 'package:stick/ui/pro/pro_chip.dart';
import 'package:stick/ui/pro/pro_screen.dart';
import 'package:stick/ui/settings/settings_screen.dart';
import 'package:stick/ui/setup/setup_flow.dart';

import '../support/fake_analytics.dart';
import '../support/fake_purchase_store.dart';

/// Deletes synchronously: real file IO never completes inside the widget
/// test's fake-async zone.
class SyncDeleteFiles extends ClipFiles {
  SyncDeleteFiles(super.root);
  @override
  Future<void> delete(String path) async {
    final f = File(path);
    if (f.existsSync()) f.deleteSync();
  }
}

class CountingSink implements ReminderSink {
  int reschedules = 0;
  @override
  Future<void> reschedule(List<Snapshot> habits, DateTime now) async =>
      reschedules++;
  @override
  Future<bool> requestPermission() async => true;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  late Directory tmp;
  late CountingSink sink;
  late StickController c;
  late List<String> log;
  late File clipFile;

  late DateTime now;

  setUp(() {
    now = DateTime(2026, 11, 20, 12);
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    tmp = Directory.systemTemp.createTempSync('settings');
    sink = CountingSink();
    log = [];
    c = StickController(
      repo: StickRepository(db),
      clock: () => now,
      reminders: sink,
      clipFiles: SyncDeleteFiles(tmp),
    );
  });
  tearDown(() {
    db.close();
    tmp.deleteSync(recursive: true);
  });

  Future<void> seed(
    WidgetTester t, {
    bool withClip = false,
    bool quiz = false,
  }) => t.runAsync(() async {
    await c.createHabit(
      name: 'Walk',
      tiny: 'Shoes on',
      why: 'Head',
      reminderMinutes: 1140,
      quizQuitDay: quiz ? QuitDayAnswer.day2 : null,
      quizReason: quiz ? QuitReason.busy : null,
    );
    if (withClip) {
      clipFile = File('${tmp.path}/a.m4a')..writeAsStringSync('x');
      await c.addClip(ClipType.voice, clipFile.path, 3000);
    }
  });

  Future<void> pump(
    WidgetTester t, {
    String manufacturer = 'Google',
    LinkOpener? openLink,
    Future<String> Function()? appVersion,
  }) async {
    final pro = ProService(store: FakePurchaseStore(), controller: c);
    addTearDown(pro.dispose);
    await t.pumpWidget(
      StickScope(
        controller: c,
        child: ProScope(
          service: pro,
          child: MaterialApp(
            theme: stickTheme(),
            home: Builder(
              builder: (ctx) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(ctx).push<void>(
                    MaterialPageRoute(
                      builder: (_) => SettingsScreen(
                        readManufacturer: () async => manufacturer,
                        openSystemSettings: () async {
                          log.add('open settings');
                          return true;
                        },
                        openLink:
                            openLink ??
                            (u) async {
                              log.add('link $u');
                              return true;
                            },
                        appVersion: appVersion ?? () async => '1.2.4',
                        onManageClips: () => log.add('manage clips'),
                        onPlayReplay: (headline) async =>
                            log.add('replay $headline'),
                        onShowHome: () => log.add('home'),
                      ),
                    ),
                  ),
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
  }

  Future<void> settleAsync(WidgetTester t) async {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await t.pumpAndSettle();
  }

  Future<void> settle(WidgetTester t) async {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await t.pumpAndSettle();
  }

  testWidgets('Settings shows Stick Pro at the top', (t) async {
    await seed(t);
    await pump(t);
    final tiles = t.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect((tiles.first.title as Text).data, 'Stick Pro');
  });

  testWidgets('list keeps clear of the navigation bar inset', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(bottom: 40);
    t.view.viewPadding = const FakeViewPadding(bottom: 40);
    addTearDown(t.view.reset);
    await seed(t);
    await pump(t);
    final list = t.widget<ListView>(find.byType(ListView));
    expect(list.padding!.resolve(TextDirection.ltr).bottom, 24 + 40);
  });

  testWidgets('changing reminder time reschedules', (t) async {
    await seed(t);
    await pump(t);
    final before = sink.reschedules;
    await t.tap(find.text('Reminder time'));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await settle(t);
    expect(sink.reschedules, before + 1);
  });

  testWidgets('edit habit needs a name and saves tiny and why', (t) async {
    await seed(t);
    await pump(t);
    await t.tap(find.text('Edit habit'));
    await t.pumpAndSettle();
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), '  ');
    await t.pump();
    expect(
      t
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .onPressed,
      isNull,
    );
    await t.enterText(fields.at(0), 'Run');
    await t.enterText(fields.at(1), '');
    await t.enterText(fields.at(2), 'Energy');
    await t.pump();
    await t.tap(find.text('Save'));
    await settle(t);
    final h = c.snapshot!.habit;
    expect(h.name, 'Run');
    expect(h.tiny, isNull);
    expect(h.why, 'Energy');
    expect(h.reminderMinutes, 1140);
  });

  testWidgets('home style switches', (t) async {
    await seed(t);
    await pump(t);
    await t.tap(find.text('Road'));
    await settle(t);
    expect(c.snapshot!.flags.homeStyle, HomeStyle.road);
  });

  testWidgets('battery tip card only on listed brands', (t) async {
    await seed(t);
    await pump(t, manufacturer: 'Google');
    expect(find.text('Open settings'), findsNothing);
  });

  testWidgets('battery tip card shows with Open settings on Xiaomi', (t) async {
    await seed(t);
    await pump(t, manufacturer: 'Xiaomi');
    await settle(t);
    await t.scrollUntilVisible(find.text('Open settings'), 200);
    await t.ensureVisible(find.text('Open settings'));
    await t.pump();
    await t.tap(find.text('Open settings'));
    await t.pump();
    expect(log, ['open settings']);
  });

  testWidgets('manage clips opens the clip list callback', (t) async {
    await seed(t);
    await pump(t);
    await t.tap(find.text('Manage clips'));
    await t.pump();
    expect(log, ['manage clips']);
  });

  testWidgets('reset asks to confirm then increases attempt number', (t) async {
    await seed(t);
    await pump(t);
    await t.scrollUntilVisible(find.text('Reset'), 200);
    await t.ensureVisible(find.text('Reset'));
    await t.pump();
    await t.tap(find.text('Reset'));
    await t.pumpAndSettle();
    expect(
      find.text('Start a new attempt. Your days stay counted.'),
      findsOneWidget,
    );
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(c.home!.attemptNumber, 1);

    await t.ensureVisible(find.text('Reset'));
    await t.pump();
    await t.tap(find.text('Reset'));
    await t.pumpAndSettle();
    await t.tap(find.text('Start new attempt'));
    await settle(t);
    expect(c.home!.attemptNumber, 2);
  });

  testWidgets('fresh start shows replay first when clips exist', (t) async {
    await seed(t, withClip: true);
    await pump(t);
    await t.scrollUntilVisible(find.text('Fresh start'), 200);
    await t.ensureVisible(find.text('Fresh start'));
    await t.pump();
    await t.tap(find.text('Fresh start'));
    await t.pumpAndSettle();
    expect(log, ['replay Day 1 you said this. Still switching?']);
    expect(find.text('Keep my clips?'), findsNothing);
    expect(find.text('Yes, start fresh'), findsOneWidget);
    await t.tap(find.text('Yes, start fresh'));
    await t.pumpAndSettle();
    expect(find.text('Keep my clips?'), findsOneWidget);
  });

  testWidgets('fresh start default deletes clips and returns to setup', (
    t,
  ) async {
    await seed(t, withClip: true);
    await pump(t);
    await t.scrollUntilVisible(find.text('Fresh start'), 200);
    await t.ensureVisible(find.text('Fresh start'));
    await t.pump();
    await t.tap(find.text('Fresh start'));
    await t.pumpAndSettle();
    await t.tap(find.text('Yes, start fresh'));
    await t.pumpAndSettle();
    await t.tap(find.text('No'));
    await settle(t);
    expect(c.needsSetup, isTrue);
    expect(clipFile.existsSync(), isFalse);
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets('fresh start can keep clips', (t) async {
    await seed(t, withClip: true);
    await pump(t);
    await t.scrollUntilVisible(find.text('Fresh start'), 200);
    await t.ensureVisible(find.text('Fresh start'));
    await t.pump();
    await t.tap(find.text('Fresh start'));
    await t.pumpAndSettle();
    await t.tap(find.text('Yes, start fresh'));
    await t.pumpAndSettle();
    await t.tap(find.text('Yes, keep'));
    await settle(t);
    expect(c.needsSetup, isTrue);
    expect(clipFile.existsSync(), isTrue);
  });

  testWidgets('fresh start without clips skips the replay', (t) async {
    await seed(t);
    await pump(t);
    await t.scrollUntilVisible(find.text('Fresh start'), 200);
    await t.ensureVisible(find.text('Fresh start'));
    await t.pump();
    await t.tap(find.text('Fresh start'));
    await t.pumpAndSettle();
    expect(log, isEmpty);
    expect(find.text('Yes, start fresh'), findsOneWidget);
  });

  testWidgets('Talk to the developer shows both rows', (t) async {
    await seed(t);
    await pump(t);
    await t.scrollUntilVisible(find.text('Talk to the developer'), 200);
    await t.scrollUntilVisible(find.text('💡 Suggest a feature'), 100);
    expect(find.text('💡 Suggest a feature'), findsOneWidget);
    await t.scrollUntilVisible(find.text('📸 Instagram @th3_on3guy'), 100);
    await t.ensureVisible(find.text('📸 Instagram @th3_on3guy'));
    await t.pump();
    await t.tap(find.text('📸 Instagram @th3_on3guy'));
    await t.pump();
    expect(log, ['link https://www.instagram.com/th3_on3guy/']);
    await t.tap(find.text('💡 Suggest a feature'));
    await t.pumpAndSettle();
    expect(find.text('What should Stick do next?'), findsWidgets);
  });

  group('more than one habit', () {
    /// Swaps in a Pro controller (a tester build) on the same database.
    void usePro() => c = StickController(
      repo: StickRepository(db),
      clock: () => now,
      reminders: sink,
      clipFiles: SyncDeleteFiles(tmp),
      allPro: true,
    );

    Future<void> addSecond(WidgetTester t) => t.runAsync(() async {
      now = now.add(const Duration(days: 1));
      await c.createHabit(name: 'Read', why: 'Calm', reminderMinutes: 1200);
    });

    Future<void> tapTile(WidgetTester t, String text) async {
      await t.scrollUntilVisible(find.text(text), 200);
      await t.ensureVisible(find.text(text));
      await t.pump();
      await t.tap(find.text(text));
      await t.pumpAndSettle();
    }

    testWidgets('free users tapping Add a habit get the Pro screen', (t) async {
      await seed(t);
      await pump(t);
      final tile = find.widgetWithText(ListTile, 'Add a habit');
      expect(
        find.descendant(of: tile, matching: find.byType(ProChip)),
        findsOneWidget,
      );
      await tapTile(t, 'Add a habit');
      expect(find.byType(ProScreen), findsOneWidget);
      expect(
        t.widget<ProScreen>(find.byType(ProScreen)).highlight,
        Feature.multipleHabits,
      );
      expect(find.byType(NudgeScreen), findsNothing);
      expect(find.byType(SetupFlow), findsNothing);
    });

    testWidgets('Pro users below day 14 see the nudge; Keep going cancels', (
      t,
    ) async {
      usePro();
      await seed(t);
      await pump(t);
      final tile = find.widgetWithText(ListTile, 'Add a habit');
      expect(
        find.descendant(of: tile, matching: find.byType(ProChip)),
        findsNothing,
      );
      await tapTile(t, 'Add a habit');
      expect(find.byType(NudgeScreen), findsOneWidget);
      expect(find.text("You're on day 1 of Walk."), findsOneWidget);
      expect(find.text('Day 1 you said: "Head"'), findsOneWidget);
      await t.tap(find.text('Keep going with Walk'));
      await settleAsync(t);
      expect(find.byType(NudgeScreen), findsNothing);
      expect(find.byType(SetupFlow), findsNothing);
      expect(c.habits, hasLength(1));
      expect(log, ['home']);
    });

    testWidgets('Add anyway runs the short setup and selects the new habit', (
      t,
    ) async {
      usePro();
      await seed(t, quiz: true);
      await pump(t);
      await tapTile(t, 'Add a habit');
      await t.tap(find.text('Add anyway'));
      await t.pumpAndSettle();
      expect(find.byType(SetupFlow), findsOneWidget);
      expect(find.text('Built for the day you quit.'), findsNothing);
      Future<void> tapText(String text) async {
        await t.tap(find.text(text).last);
        await t.pumpAndSettle();
      }

      await tapText('Read');
      await tapText('Continue');
      await t.enterText(find.byType(TextField), 'Calm');
      await tapText('Continue');
      await tapText('Continue');
      await settleAsync(t);
      await tapText('I promise');
      await settleAsync(t);
      expect(find.byType(SetupFlow), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(c.habits.map((h) => h.name), ['Walk', 'Read']);
      expect(c.snapshot!.habit.name, 'Read');
      expect(c.snapshot!.habit.quizQuitDay, QuitDayAnswer.day2);
      expect(c.snapshot!.habit.quizReason, QuitReason.busy);
      expect(c.snapshot!.habit.reminderMinutes, 1140);
      expect(log, ['home']);
    });

    group('fresh start on one of two habits', () {
      late File readClip;

      Future<void> seedTwoWithClip(WidgetTester t) async {
        await seed(t);
        await addSecond(t);
        await t.runAsync(() async {
          readClip = File('${tmp.path}/r.m4a')..writeAsStringSync('x');
          await c.addClip(ClipType.voice, readClip.path, 3000);
        });
      }

      Future<void> startFresh(WidgetTester t, {required String keep}) async {
        await tapTile(t, 'Fresh start');
        await t.tap(find.text('Yes, start fresh'));
        await t.pumpAndSettle();
        await t.tap(find.text(keep));
        await settleAsync(t);
      }

      Future<void> finishSetup(WidgetTester t) async {
        Future<void> tapText(String text) async {
          await t.tap(find.text(text).last);
          await t.pumpAndSettle();
        }

        expect(find.text('Built for the day you quit.'), findsNothing);
        await tapText('Meditate');
        await tapText('Continue');
        await t.enterText(find.byType(TextField), 'Loose');
        await tapText('Continue');
        await tapText('Continue');
        await settleAsync(t);
        await tapText('I promise');
        await settleAsync(t);
      }

      testWidgets('sets up the replacement first, then swaps it in at the '
          'same place with the kept clips', (t) async {
        usePro();
        await seedTwoWithClip(t);
        await pump(t);
        expect(c.snapshot!.habit.name, 'Read');
        await startFresh(t, keep: 'Yes, keep');
        // Nothing is deleted before setup is done.
        expect(find.byType(SetupFlow), findsOneWidget);
        expect(c.habits.map((h) => h.name), ['Walk', 'Read']);
        await finishSetup(t);
        expect(find.byType(SetupFlow), findsNothing);
        expect(c.habits.map((h) => h.name), ['Walk', 'Meditate']);
        expect(c.snapshot!.habit.name, 'Meditate');
        expect(c.snapshot!.clips.single.path, readClip.path);
        expect(readClip.existsSync(), isTrue);
        expect(c.homes.keys.first, 1); // Walk untouched
        expect(log.last, 'home');
      });

      testWidgets('backing out of setup changes nothing', (t) async {
        usePro();
        await seedTwoWithClip(t);
        await pump(t);
        await startFresh(t, keep: 'No');
        expect(find.byType(SetupFlow), findsOneWidget);
        await t.binding.handlePopRoute();
        await settleAsync(t);
        expect(find.byType(SetupFlow), findsNothing);
        expect(c.habits.map((h) => h.name), ['Walk', 'Read']);
        expect(c.snapshot!.habit.name, 'Read');
        expect(c.snapshot!.clips, hasLength(1));
        expect(readClip.existsSync(), isTrue);
      });

      testWidgets('a free user starting the usable habit over keeps the new '
          'one usable', (t) async {
        usePro();
        await seed(t);
        await addSecond(t);
        await t.runAsync(() async {
          c = StickController(
            repo: StickRepository(db),
            clock: () => now,
            reminders: sink,
            clipFiles: SyncDeleteFiles(tmp),
            allPro: false,
          );
          await c.open();
        });
        expect(c.snapshot!.habit.name, 'Walk');
        await pump(t);
        await tapTile(t, 'Fresh start');
        await t.tap(find.text('Yes, start fresh'));
        await settleAsync(t);
        expect(find.byType(ProScreen), findsNothing);
        expect(find.byType(SetupFlow), findsOneWidget);
        await finishSetup(t);
        expect(c.habits.map((h) => h.name), ['Meditate', 'Read']);
        expect(c.usableHabitIds, {c.selectedHabitId});
        expect(c.snapshot!.habit.name, 'Meditate');
      });
    });

    testWidgets('at day 14 there is no nudge', (t) async {
      usePro();
      await seed(t);
      await t.runAsync(() async {
        for (var i = 0; i < 13; i++) {
          await c.checkIn();
          now = now.add(const Duration(days: 1));
          await c.open();
        }
      });
      expect(c.home!.dayNumber, 14);
      await pump(t);
      await tapTile(t, 'Add a habit');
      expect(find.byType(NudgeScreen), findsNothing);
      expect(find.byType(SetupFlow), findsOneWidget);
    });

    testWidgets('the last habit cannot be archived', (t) async {
      usePro();
      await seed(t);
      await pump(t);
      await t.scrollUntilVisible(find.text('Fresh start'), 200);
      expect(find.text('Archive this habit'), findsNothing);
      expect(find.text('Archived habits'), findsNothing);
    });

    testWidgets('archive asks first, then hides the habit and stops its '
        'reminders', (t) async {
      usePro();
      await seed(t);
      await addSecond(t);
      await pump(t);
      expect(c.snapshot!.habit.name, 'Read');
      await tapTile(t, 'Archive this habit');
      expect(find.text('Archive Read?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(c.homes.keys, [1, 2]);

      await tapTile(t, 'Archive this habit');
      await t.tap(find.widgetWithText(TextButton, 'Archive'));
      await settleAsync(t);
      expect(c.homes.keys, [1]);
      expect(c.snapshot!.habit.name, 'Walk');
      expect(c.remindedHabitIds, {1});
      expect(find.text('Archive this habit'), findsNothing);
      await t.scrollUntilVisible(find.text('Archived habits'), 200);
      expect(find.text('Archived habits'), findsOneWidget);
    });

    testWidgets('Archived habits lists them and Restore brings one back', (
      t,
    ) async {
      usePro();
      await seed(t);
      await addSecond(t);
      await t.runAsync(() => c.setArchived(2, true));
      await pump(t);
      await tapTile(t, 'Archived habits');
      expect(find.byType(ArchivedScreen), findsOneWidget);
      expect(find.text('Read'), findsOneWidget);
      await t.tap(find.text('Restore'));
      await settleAsync(t);
      expect(c.homes.keys, [1, 2]);
      expect(find.text('Read'), findsNothing);
    });

    testWidgets('free users can restore an archived habit; it comes back '
        'read-only and the current habit stays usable', (t) async {
      usePro();
      await seed(t);
      await addSecond(t);
      await t.runAsync(() async {
        await c.setArchived(1, true); // the older habit, Walk
        // Pro ends: back to a free controller on the same data.
        c = StickController(
          repo: StickRepository(db),
          clock: () => now,
          reminders: sink,
          allPro: false,
        );
        await c.open();
      });
      expect(c.usableHabitIds, {2});
      await pump(t);
      await tapTile(t, 'Archived habits');
      expect(find.text('Walk'), findsOneWidget);
      await t.tap(find.text('Restore'));
      await settleAsync(t);
      expect(find.byType(ProScreen), findsNothing);
      expect(c.homes.keys.toSet(), {1, 2});
      expect(c.usableHabitIds, {2});
      expect(c.isReadOnly(1), isTrue);
      expect(c.remindedHabitIds, {2});
    });

    testWidgets('a read-only habit hides edit, reminder time and reset', (
      t,
    ) async {
      c = StickController(
        repo: StickRepository(db),
        clock: () => now,
        reminders: sink,
        allPro: false,
      );
      await seed(t);
      await addSecond(t);
      await t.runAsync(() async {
        await c.recordOwned(const OwnedPurchases(lifetime: true));
        await c.recordOwned(const OwnedPurchases());
        await c.selectHabit(2);
      });
      await pump(t);
      expect(c.isReadOnly(2), isTrue);
      expect(find.text('Edit habit'), findsNothing);
      expect(find.text('Reminder time'), findsNothing);
      await t.scrollUntilVisible(find.text('Fresh start'), 200);
      expect(find.text('Reset'), findsNothing);
      // Free users can still archive to swap the active habit.
      expect(find.text('Archive this habit'), findsOneWidget);
    });

    testWidgets('after the one free switch, archiving the usable habit says '
        'to renew', (t) async {
      c = StickController(
        repo: StickRepository(db),
        clock: () => now,
        reminders: sink,
        allPro: false,
      );
      await seed(t);
      await addSecond(t);
      await t.runAsync(() async {
        await c.recordOwned(const OwnedPurchases(lifetime: true));
        await c.recordOwned(const OwnedPurchases());
        await c.setFreeHabit(2);
        await c.selectHabit(2);
      });
      await pump(t);
      expect(c.canCheckIn(2), isTrue);
      await tapTile(t, 'Archive this habit');
      await t.pumpAndSettle();
      expect(
        find.text('Renew Stick Pro to change your free habit'),
        findsOneWidget,
      );
      expect(find.text('Archive Read?'), findsNothing);
      expect(c.homes.keys, [1, 2]);
    });
  });

  testWidgets('Share anonymous usage switch starts on and toggles shareUsage', (
    t,
  ) async {
    final analytics = FakeAnalytics();
    c = StickController(
      repo: StickRepository(db),
      clock: () => now,
      reminders: sink,
      clipFiles: SyncDeleteFiles(tmp),
      analytics: analytics,
    );
    await t.runAsync(c.open);
    await seed(t);
    await pump(t);

    final title = find.text('Share anonymous usage');
    await t.scrollUntilVisible(title, 200);
    expect(title, findsOneWidget);
    expect(
      find.text(
        "Counts like 'checked in on day 3'. Never your habit, notes or clips.",
      ),
      findsOneWidget,
    );
    final tileFinder = find.ancestor(
      of: title,
      matching: find.byType(SwitchListTile),
    );
    await t.ensureVisible(tileFinder);
    await t.pump();
    expect(t.widget<SwitchListTile>(tileFinder).value, isTrue);
    expect(c.shareUsage, isTrue);

    await t.tap(tileFinder);
    await settle(t);
    expect(c.shareUsage, isFalse);
    expect(analytics.enabled, isFalse);
    expect(t.widget<SwitchListTile>(tileFinder).value, isFalse);

    await t.tap(tileFinder);
    await settle(t);
    expect(c.shareUsage, isTrue);
    expect(analytics.enabled, isTrue);
    for (final e in analytics.events) {
      expect(propsAreSafe(e.props), isTrue, reason: '$e');
    }
  });

  group('Delete my usage data', () {
    Future<void> openSheet(WidgetTester t) async {
      final row = find.text('Delete my usage data');
      await t.scrollUntilVisible(row, 200);
      await t.ensureVisible(row);
      await t.pump();
      expect(
        find.text('Ask the developer to delete what Stick has shared'),
        findsOneWidget,
      );
      await t.tap(row);
      await t.pumpAndSettle();
    }

    testWidgets('sheet shows empty state when no id', (t) async {
      final analytics = FakeAnalytics();
      await t.runAsync(() async {
        await StickRepository(db).setFlags(
          const Flags(homeStyle: HomeStyle.bigNumber, shareUsage: false),
        );
        c = StickController(
          repo: StickRepository(db),
          clock: () => now,
          reminders: sink,
          clipFiles: SyncDeleteFiles(tmp),
          analytics: analytics,
        );
        await c.open();
      });
      await seed(t);
      await pump(t, appVersion: () async => '1.2.4');

      expect(c.usageId, isNull);
      await openSheet(t);

      expect(
        find.text(
          "Stick hasn't shared any usage data from this phone, so there's nothing to delete.",
        ),
        findsOneWidget,
      );
      expect(find.text('OK'), findsOneWidget);
      expect(find.text('Email request'), findsNothing);
    });

    testWidgets('sheet shows id and copies', (t) async {
      String? copied;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final analytics = FakeAnalytics();
      c = StickController(
        repo: StickRepository(db),
        clock: () => now,
        reminders: sink,
        clipFiles: SyncDeleteFiles(tmp),
        analytics: analytics,
      );
      await t.runAsync(c.open);
      await seed(t);
      await pump(t, appVersion: () async => '1.2.4');

      expect(c.usageId, 'id-1');
      await openSheet(t);

      final screenHeight = t.view.physicalSize.height / t.view.devicePixelRatio;
      expect(
        t.getSize(find.byType(BottomSheet)).height,
        lessThan(screenHeight - 100),
      );

      expect(find.text('id-1'), findsOneWidget);
      await t.tap(find.text('Copy'));
      await t.pumpAndSettle();

      expect(copied, 'id-1');
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Copied'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('email request opens mailto and resets', (t) async {
      final uris = <Uri>[];
      final analytics = FakeAnalytics();
      c = StickController(
        repo: StickRepository(db),
        clock: () => now,
        reminders: sink,
        clipFiles: SyncDeleteFiles(tmp),
        analytics: analytics,
      );
      await t.runAsync(c.open);
      await seed(t);
      await pump(
        t,
        openLink: (u) async {
          uris.add(u);
          return true;
        },
        appVersion: () async => '1.2.4',
      );

      await openSheet(t);
      await t.tap(find.text('Email request'));
      await settle(t);

      expect(uris, [deletionMailto(anonymousId: 'id-1', appVersion: '1.2.4')]);
      expect(find.text('Email request'), findsNothing);
      expect(c.usageId, isNot('id-1'));
    });

    testWidgets('failed email keeps id', (t) async {
      final analytics = FakeAnalytics();
      c = StickController(
        repo: StickRepository(db),
        clock: () => now,
        reminders: sink,
        clipFiles: SyncDeleteFiles(tmp),
        analytics: analytics,
      );
      await t.runAsync(c.open);
      await seed(t);
      await pump(
        t,
        openLink: (_) async => false,
        appVersion: () async => '1.2.4',
      );

      await openSheet(t);
      await t.tap(find.text('Email request'));
      await settle(t);

      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(
            'No email app found. Copy the ID and email oneguyatwork@gmail.com.',
          ),
        ),
        findsOneWidget,
      );
      expect(c.usageId, 'id-1');
    });
  });
}
