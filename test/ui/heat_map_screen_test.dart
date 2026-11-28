import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/controller/stick_scope.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/theme.dart';
import 'package:stick/ui/history/heat_map_screen.dart';

import '../support/multi_habit.dart';

class FakeController extends StickController {
  FakeController(db_.StickDatabase db, this._snap)
    : super(
        repo: StickRepository(db),
        clock: DateTime.now,
        reminders: NoopReminderSink(),
      );
  final Snapshot _snap;
  @override
  Snapshot? get snapshot => _snap;
  @override
  bool get loaded => true;
  @override
  String get today => '2026-11-28';
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  setUp(() => db = db_.StickDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> pump(WidgetTester t) async {
    final snap = Snapshot(
      habit: Habit(
        id: 1,
        name: 'Walk',
        tiny: null,
        why: 'x',
        reminderMinutes: 1140,
        createdAt: DateTime(2026, 11, 1),
        emoji: '🚶',
      ),
      current: const Attempt(number: 1, startDay: '2026-11-23', quitTarget: 3),
      ended: const [],
      allCheckIns: const [
        CheckIn(day: '2026-11-23', attempt: 1, tiny: false),
        CheckIn(day: '2026-11-24', attempt: 1, tiny: false),
        CheckIn(day: '2026-11-26', attempt: 1, tiny: false),
      ],
      clips: const [],
      flags: const Flags(homeStyle: HomeStyle.bigNumber),
    );
    await t.pumpWidget(
      StickScope(
        controller: FakeController(db, snap),
        child: MaterialApp(theme: stickTheme(), home: const HeatMapScreen()),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('Pro users see the header with totals and best run', (t) async {
    await pump(t);
    expect(
      find.text('🚶 Walk · 3 check-ins · best run 2 days'),
      findsOneWidget,
    );
    expect(find.text('Nov'), findsOneWidget);
  });

  testWidgets('tapping a missed cell says Missed', (t) async {
    await pump(t);
    await t.tap(find.byKey(const ValueKey('cell-2026-11-25')));
    await t.pump();
    expect(find.text('25 Nov · Missed'), findsOneWidget);
  });

  testWidgets('tapping a showed-up cell says Showed up', (t) async {
    await pump(t);
    await t.tap(find.byKey(const ValueKey('cell-2026-11-24')));
    await t.pump();
    expect(find.text('24 Nov · Showed up'), findsOneWidget);
  });

  testWidgets('weekday letters M T W T F S S render in order, pinned', (
    t,
  ) async {
    await pump(t);
    final col = find.byKey(const ValueKey('weekday-letters'));
    final letters = t
        .widgetList<Text>(find.descendant(of: col, matching: find.byType(Text)))
        .map((w) => w.data)
        .toList();
    expect(letters, ['M', 'T', 'W', 'T', 'F', 'S', 'S']);
    final ys = [
      for (final e
          in find.descendant(of: col, matching: find.byType(Text)).evaluate())
        t.getTopLeft(find.byWidget(e.widget)).dy,
    ];
    expect([...ys]..sort(), ys);
    // Row alignment: Monday letter sits level with a Monday cell.
    expect(
      ys.first,
      closeTo(
        t.getTopLeft(find.byKey(const ValueKey('cell-2026-11-23'))).dy,
        4,
      ),
    );
  });

  group('several habits', () {
    late DateTime now;
    late StickController c;

    setUp(() {
      now = DateTime(2026, 11, 20, 12);
      c = StickController(
        repo: StickRepository(db),
        clock: () => now,
        reminders: RecordingSink(),
        allPro: true,
      );
    });

    testWidgets('one habit shows no picker', (t) async {
      await t.runAsync(() async {
        await c.open();
        await c.createHabit(name: 'Walk', why: 'a', reminderMinutes: 1140);
      });
      await pumpWithScopes(t, c, const HeatMapScreen());
      expect(find.byKey(const ValueKey('history-habit-1')), findsNothing);
      expect(find.text('Archived'), findsNothing);
    });

    testWidgets('the picker switches habits and Archived shows archived ones', (
      t,
    ) async {
      await t.runAsync(() async {
        await seedTwo(c, (d) => now = now.add(d));
        await c.checkIn(); // Read
        await c.createHabit(
          name: 'Run',
          why: 'c',
          reminderMinutes: 600,
          emoji: '🏃',
        );
        await c.setArchived(3, true);
        await c.selectHabit(2);
      });
      await pumpWithScopes(t, c, const HeatMapScreen());
      // Opens on the selected habit.
      expect(
        find.text('📖 Read · 1 check-ins · best run 1 days'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('history-habit-3')), findsNothing);

      await t.tap(find.byKey(const ValueKey('history-habit-1')));
      await t.pumpAndSettle();
      expect(
        find.text('🚶 Walk · 0 check-ins · best run 0 days'),
        findsOneWidget,
      );

      await t.tap(find.text('Archived'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('history-habit-1')), findsNothing);
      expect(find.byKey(const ValueKey('history-habit-3')), findsOneWidget);
      expect(
        find.text('🏃 Run · 0 check-ins · best run 0 days'),
        findsOneWidget,
      );

      await t.tap(find.text('Archived'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('history-habit-1')), findsOneWidget);
    });
  });
}
