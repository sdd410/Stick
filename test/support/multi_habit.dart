import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/pro_scope.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/controller/stick_scope.dart';
import 'package:stick/data/repository.dart';
import 'package:stick/services/pro_service.dart';
import 'package:stick/theme.dart';

import 'fake_purchase_store.dart';

/// Remembers the habits the last reschedule got.
class RecordingSink implements ReminderSink {
  List<Snapshot> last = const [];
  int reschedules = 0;

  List<String> get names => [for (final s in last) s.habit.name];

  @override
  Future<void> reschedule(List<Snapshot> habits, DateTime now) async {
    reschedules++;
    last = habits;
  }

  @override
  Future<bool> requestPermission() async => true;
}

/// Creates Walk, then Read a day later (Read ends up selected).
Future<void> seedTwo(StickController c, void Function(Duration) advance) async {
  await c.open();
  await c.createHabit(
    name: 'Walk',
    why: 'Clear head',
    reminderMinutes: 1140,
    emoji: '🚶',
  );
  advance(const Duration(days: 1));
  await c.createHabit(
    name: 'Read',
    why: 'Calm',
    reminderMinutes: 1200,
    emoji: '📖',
  );
}

/// Pumps [child] with the controller and a Pro service above the navigator.
Future<void> pumpWithScopes(
  WidgetTester t,
  StickController c,
  Widget child,
) async {
  final pro = ProService(store: FakePurchaseStore(), controller: c);
  addTearDown(pro.dispose);
  await t.pumpWidget(
    StickScope(
      controller: c,
      child: ProScope(
        service: pro,
        child: MaterialApp(theme: stickTheme(), home: child),
      ),
    ),
  );
  await t.pumpAndSettle();
}

/// Lets real async work (sqlite) finish, then settles animations.
Future<void> settleAsync(WidgetTester t) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await t.pumpAndSettle();
}
