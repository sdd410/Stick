import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/theme.dart';
import 'package:stick/ui/habits/nudge_screen.dart';

final walk = Habit(
  id: 1,
  name: 'Walk',
  tiny: null,
  why: 'Clear head',
  reminderMinutes: 1140,
  createdAt: DateTime(2026, 11, 1),
  emoji: '🚶',
);

final dayOne = Clip(
  id: 7,
  type: ClipType.voice,
  path: '/x/a.m4a',
  recordedAt: DateTime(2026, 11, 1),
  dayNumber: 1,
  durationMs: 3000,
  attempt: 1,
);

void main() {
  late List<String> log;
  setUp(() => log = []);

  Future<void> pump(
    WidgetTester t, {
    Habit? habit,
    Clip? clip,
    bool canPlay = true,
  }) async {
    await t.pumpWidget(
      MaterialApp(
        theme: stickTheme(),
        home: NudgeScreen(
          habit: habit ?? walk,
          dayNumber: 6,
          dayOneClip: clip,
          onPlayClip: canPlay ? (c) async => log.add('play ${c.id}') : null,
          onKeepGoing: () => log.add('keep'),
          onAddAnyway: () => log.add('add'),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('shows the day and the Day 1 why', (t) async {
    await pump(t);
    expect(find.text("You're on day 6 of Walk."), findsOneWidget);
    expect(find.text('Day 1 you said: "Clear head"'), findsOneWidget);
    expect(log, isEmpty);
  });

  testWidgets('Keep going is primary, Add anyway secondary', (t) async {
    await pump(t);
    expect(
      find.widgetWithText(FilledButton, 'Keep going with Walk'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextButton, 'Add anyway'), findsOneWidget);
    await t.tap(find.text('Keep going with Walk'));
    await t.tap(find.text('Add anyway'));
    expect(log, ['keep', 'add']);
  });

  testWidgets('a Day 1 clip plays instead of the why line', (t) async {
    await pump(t, clip: dayOne);
    expect(find.text('Day 1 you said: "Clear head"'), findsNothing);
    expect(find.text('Day 1 you said:'), findsOneWidget);
    // Opens once by itself, then again on tap.
    expect(log, ['play 7']);
    await t.tap(find.text('▶ Play your Day 1 message'));
    await t.pump();
    expect(log, ['play 7', 'play 7']);
  });

  testWidgets('without a way to play, the why line shows', (t) async {
    await pump(t, clip: dayOne, canPlay: false);
    expect(find.text('Day 1 you said: "Clear head"'), findsOneWidget);
    expect(log, isEmpty);
  });

  testWidgets('a blank why shows no quote', (t) async {
    await pump(t, habit: walk.copyWith(why: '  '));
    expect(find.textContaining('Day 1 you said'), findsNothing);
    expect(find.text("You're on day 6 of Walk."), findsOneWidget);
  });
}
