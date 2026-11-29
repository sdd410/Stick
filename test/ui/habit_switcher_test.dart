import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/ui/habits/habit_switcher.dart';
import 'package:stick/ui/home/home_screen.dart';

import '../support/multi_habit.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  late RecordingSink sink;
  late DateTime now;
  late StickController c;

  setUp(() {
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    sink = RecordingSink();
    now = DateTime(2026, 11, 20, 12);
    c = StickController(
      repo: StickRepository(db),
      clock: () => now,
      reminders: sink,
      allPro: true,
    );
  });
  tearDown(() => db.close());

  final switcher = find.byKey(const Key('habit-switcher'));

  Future<void> openSheet(WidgetTester t) async {
    await t.tap(switcher);
    await t.pumpAndSettle();
  }

  Finder inSheet(Finder f) =>
      find.descendant(of: find.byType(HabitSwitcherSheet), matching: f);

  testWidgets('one habit shows no switcher; two show it and switching '
      'changes Home', (t) async {
    await t.runAsync(() async {
      await c.open();
      await c.createHabit(
        name: 'Walk',
        why: 'Clear head',
        reminderMinutes: 1140,
        emoji: '🚶',
      );
    });
    await pumpWithScopes(t, c, const HomeScreen());
    expect(find.text('Walk'), findsOneWidget);
    expect(switcher, findsNothing);

    await t.runAsync(() async {
      now = now.add(const Duration(days: 1));
      await c.createHabit(
        name: 'Read',
        why: 'Calm',
        reminderMinutes: 1200,
        emoji: '📖',
      );
    });
    await t.pumpAndSettle();
    expect(find.text('Read'), findsOneWidget);
    expect(switcher, findsOneWidget);

    await openSheet(t);
    expect(inSheet(find.text('Walk')), findsOneWidget);
    expect(inSheet(find.text('Read')), findsOneWidget);
    // Walk started a day earlier and was never checked in: paused, day 1.
    expect(inSheet(find.text('Day 1')), findsNWidgets(2));
    expect(inSheet(find.text('✓')), findsNothing);
    expect(inSheet(find.text('Read-only')), findsNothing);

    await t.tap(inSheet(find.text('Walk')));
    await settleAsync(t);
    expect(find.byType(HabitSwitcherSheet), findsNothing);
    expect(c.selectedHabitId, 1);
    expect(find.text('Walk'), findsOneWidget);
    expect(find.text('Read'), findsNothing);
  });

  testWidgets('the sheet marks a habit done today with a check', (t) async {
    await t.runAsync(() async {
      await seedTwo(c, (d) => now = now.add(d));
      await c.checkIn(); // Read
    });
    await pumpWithScopes(t, c, const HomeScreen());
    await openSheet(t);
    final readRow = find.byKey(const ValueKey('habit-row-2'));
    expect(
      find.descendant(of: readRow, matching: find.text('✓')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: readRow, matching: find.text('Day 2')),
      findsOneWidget,
    );
  });

  testWidgets('archive hides a habit from the switcher and stops its '
      'reminders', (t) async {
    await t.runAsync(() async {
      await seedTwo(c, (d) => now = now.add(d));
      await c.createHabit(
        name: 'Run',
        why: 'Legs',
        reminderMinutes: 600,
        emoji: '🏃',
      );
    });
    await pumpWithScopes(t, c, const HomeScreen());
    expect(sink.names, ['Walk', 'Read', 'Run']);
    await t.runAsync(() => c.setArchived(2, true));
    await t.pumpAndSettle();
    expect(sink.names, ['Walk', 'Run']);
    await openSheet(t);
    expect(inSheet(find.text('Read')), findsNothing);
    expect(inSheet(find.text('Walk')), findsOneWidget);
    expect(inSheet(find.text('Run')), findsOneWidget);

    // Down to one live habit: no switcher at all.
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    await t.runAsync(() => c.setArchived(3, true));
    await t.pumpAndSettle();
    expect(switcher, findsNothing);
    expect(sink.names, ['Walk']);
  });

  testWidgets('read-only habits are labelled in the sheet', (t) async {
    final pc = StickController(
      repo: StickRepository(db),
      clock: () => now,
      reminders: sink,
      allPro: false,
    );
    await t.runAsync(() async {
      await seedTwo(pc, (d) => now = now.add(d));
      await pc.recordOwned(const OwnedPurchases());
    });
    await pumpWithScopes(t, pc, const HomeScreen());
    await openSheet(t);
    final readRow = find.byKey(const ValueKey('habit-row-2'));
    expect(
      find.descendant(of: readRow, matching: find.text('Read-only')),
      findsOneWidget,
    );
    final walkRow = find.byKey(const ValueKey('habit-row-1'));
    expect(
      find.descendant(of: walkRow, matching: find.text('Read-only')),
      findsNothing,
    );
  });
}
