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
  FakeController(db_.StickDatabase db, this._snap, {bool pro = true})
    : super(
        repo: StickRepository(db),
        clock: DateTime.now,
        reminders: NoopReminderSink(),
        allPro: pro,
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

  Future<void> pump(
    WidgetTester t, {
    List<CheckIn>? checkIns,
    List<Attempt> ended = const [],
    Attempt current = const Attempt(
      number: 1,
      startDay: '2026-11-23',
      quitTarget: 3,
    ),
    bool pro = true,
  }) async {
    // A ~360dp phone.
    t.view.physicalSize = const Size(1080, 2160);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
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
      current: current,
      ended: ended,
      allCheckIns:
          checkIns ??
          const [
            CheckIn(day: '2026-11-23', attempt: 1, tiny: false),
            CheckIn(day: '2026-11-24', attempt: 1, tiny: false),
            CheckIn(day: '2026-11-26', attempt: 1, tiny: true),
          ],
      clips: const [],
      flags: const Flags(homeStyle: HomeStyle.bigNumber),
    );
    await t.pumpWidget(
      StickScope(
        controller: FakeController(db, snap, pro: pro),
        child: MaterialApp(theme: stickTheme(), home: const HeatMapScreen()),
      ),
    );
    await t.pumpAndSettle();
  }

  Finder cells() => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('cell-'),
  );

  testWidgets('without Pro the page shows a lock, never the grid', (t) async {
    await pump(t, pro: false);
    expect(cells(), findsNothing);
    expect(find.text('3 check-ins'), findsNothing);
    expect(find.byKey(const Key('history-locked')), findsOneWidget);
    expect(find.text('See Stick Pro'), findsOneWidget);
  });

  testWidgets('header: check-ins, best run and the start day', (t) async {
    await pump(t);
    expect(find.text('3 check-ins'), findsOneWidget);
    expect(find.text('best run 2 days · started 23 Nov'), findsOneWidget);
    expect(find.text('🚶 Walk'), findsOneWidget);
  });

  testWidgets('a 3-day-old habit still gets the full 16 weeks, fitting the '
      'width with no horizontal scroll', (t) async {
    await pump(t);
    expect(cells(), findsNWidgets(112));
    expect(
      find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
      ),
      findsNothing,
    );
    final width = t.view.physicalSize.width / t.view.devicePixelRatio;
    for (final e in cells().evaluate()) {
      final r = t.getRect(find.byWidget(e.widget));
      expect(r.right, lessThanOrEqualTo(width));
      expect(r.width, greaterThanOrEqualTo(12)); // big squares
    }
    // Months on top: the window starts in August.
    expect(find.text('Aug'), findsOneWidget);
    expect(find.text('Nov'), findsOneWidget);
  });

  testWidgets('tapping a cell names the day', (t) async {
    await pump(t);
    Future<void> tap(String day) async {
      await t.tap(find.byKey(ValueKey('cell-$day')));
      await t.pump();
    }

    await tap('2026-11-25');
    expect(find.text('25 Nov · Missed'), findsOneWidget);
    await tap('2026-11-24');
    expect(find.text('24 Nov · Showed up'), findsOneWidget);
    await tap('2026-11-26');
    expect(find.text('26 Nov · Tiny version'), findsOneWidget);
    // Faint squares say nothing.
    await t.tap(find.byKey(const ValueKey('cell-2026-11-10')));
    await t.pump();
    expect(find.textContaining('10 Nov'), findsNothing);
  });

  testWidgets('legend and stats', (t) async {
    await pump(t);
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Tiny'), findsOneWidget);
    expect(find.text('Showed up'), findsOneWidget);
    // Days 23..27 past (5), 3 done: 60%. Run ends on 26, 27 missed: 0.
    expect(find.text('current run'), findsOneWidget);
    expect(find.text('since you started'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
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
        t.getCenter(find.byWidget(e.widget)).dy,
    ];
    expect([...ys]..sort(), ys);
    // Row alignment: Monday letter sits level with a Monday cell.
    expect(
      ys.first,
      closeTo(t.getCenter(find.byKey(const ValueKey('cell-2026-11-23'))).dy, 3),
    );
  });

  testWidgets('a year chip shows that whole year in small squares', (t) async {
    await pump(t);
    expect(find.byKey(const ValueKey('range-recent')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('range-2026')));
    await t.pumpAndSettle();
    expect(cells(), findsNWidgets(365));
    expect(find.byKey(const ValueKey('cell-2026-01-01')), findsOneWidget);
    expect(find.byKey(const ValueKey('weekday-letters')), findsNothing);
    final width = t.view.physicalSize.width / t.view.devicePixelRatio;
    expect(
      t.getRect(find.byKey(const ValueKey('cell-2026-12-31'))).right,
      lessThanOrEqualTo(width),
    );
    expect(find.text('Jan'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('cell-2026-11-25')));
    await t.pump();
    expect(find.text('25 Nov · Missed'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('range-recent')));
    await t.pumpAndSettle();
    expect(cells(), findsNWidgets(112));
  });

  testWidgets('a fresh start draws a divider before its week', (t) async {
    await pump(
      t,
      ended: const [
        Attempt(
          number: 1,
          startDay: '2026-11-02',
          quitTarget: 3,
          endedDay: '2026-11-18',
        ),
      ],
      current: const Attempt(number: 2, startDay: '2026-11-18', quitTarget: 3),
      checkIns: const [],
    );
    expect(find.byKey(const ValueKey('attempt-divider')), findsOneWidget);
    final divider = t.getRect(find.byKey(const ValueKey('attempt-divider')));
    final monday = t.getRect(find.byKey(const ValueKey('cell-2026-11-16')));
    expect(divider.right, lessThanOrEqualTo(monday.left));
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
      expect(find.text('1 check-in'), findsOneWidget);
      expect(find.text('best run 1 day · started 21 Nov'), findsOneWidget);
      expect(find.byKey(const ValueKey('history-habit-3')), findsNothing);

      await t.tap(find.byKey(const ValueKey('history-habit-1')));
      await t.pumpAndSettle();
      expect(find.text('0 check-ins'), findsOneWidget);
      expect(find.text('best run 0 days · started 20 Nov'), findsOneWidget);

      await t.tap(find.text('Archived'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('history-habit-1')), findsNothing);
      expect(find.byKey(const ValueKey('history-habit-3')), findsOneWidget);
      expect(find.text('best run 0 days · started 21 Nov'), findsOneWidget);

      await t.tap(find.text('Archived'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('history-habit-1')), findsOneWidget);
    });
  });
}
