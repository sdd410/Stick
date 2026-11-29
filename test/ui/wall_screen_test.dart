import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/controller/stick_scope.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/theme.dart';
import 'package:stick/ui/celebration/wall_screen.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  late StickController c;
  setUp(() {
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    c = StickController(
      repo: StickRepository(db),
      clock: () => DateTime(2026, 11, 20, 12),
      reminders: NoopReminderSink(),
    );
  });
  tearDown(() => db.close());

  Future<void> pump(
    WidgetTester t, {
    required int quitTarget,
    required bool known,
    VoidCallback? onInstagram,
  }) => t.pumpWidget(
    StickScope(
      controller: c,
      child: MaterialApp(
        theme: stickTheme(),
        home: WallScreen(
          quitTarget: quitTarget,
          known: known,
          onInstagram: onInstagram,
        ),
      ),
    ),
  );

  testWidgets('known wall copy uses their numbers', (t) async {
    await pump(t, quitTarget: 7, known: true);
    expect(find.text('Day 8.'), findsOneWidget);
    expect(find.text('Last time you stopped at day 7.'), findsOneWidget);
    expect(find.text('Not this time.'), findsOneWidget);
    expect(find.text('Keep going'), findsOneWidget);
  });

  testWidgets('unknown wall copy falls back to day 3', (t) async {
    await pump(t, quitTarget: 3, known: false);
    expect(find.text('Day 4.'), findsOneWidget);
    expect(find.text('Most people quit by day 3.'), findsOneWidget);
    expect(find.text('Not you.'), findsOneWidget);
  });

  testWidgets('the Instagram link calls onInstagram', (t) async {
    var taps = 0;
    await pump(t, quitTarget: 3, known: false, onInstagram: () => taps++);
    await t.tap(find.text('Made it? Tell me on Instagram →'));
    expect(taps, 1);
  });
}
