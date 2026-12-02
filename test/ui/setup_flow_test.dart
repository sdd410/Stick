import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/app.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/controller/stick_scope.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/analytics_events.dart';
import 'package:stick/domain/onboarding.dart';
import 'package:stick/services/analytics.dart';
import 'package:stick/theme.dart';
import 'package:stick/ui/setup/setup_flow.dart';
import 'package:stick/ui/setup/setup_widgets.dart';

import '../support/fake_analytics.dart';

class _Sink implements ReminderSink {
  _Sink({this.throws = false});
  final bool throws;
  int asked = 0;

  /// When set, rescheduling waits on it, which holds a save open.
  Completer<void>? hold;

  @override
  Future<void> reschedule(List<Snapshot> habits, DateTime now) async {
    await hold?.future;
  }

  @override
  Future<bool> requestPermission() async {
    asked++;
    if (throws) throw StateError('no permission plugin');
    return false;
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  late StickController c;
  late _Sink sink;
  late int finished;
  late int recorded;

  Future<void> pump(
    WidgetTester t, {
    bool sinkThrows = false,
    bool canRecord = false,
    Size size = const Size(400, 860),
    double textScale = 1,
    Analytics analytics = const NoopAnalytics(),
  }) async {
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    sink = _Sink(throws: sinkThrows);
    c = StickController(
      repo: StickRepository(db),
      clock: () => DateTime(2026, 11, 20, 12),
      reminders: sink,
      analytics: analytics,
    );
    finished = 0;
    recorded = 0;
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(c.open);
    await t.pumpWidget(
      StickScope(
        controller: c,
        child: MaterialApp(
          theme: stickTheme(),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: SetupFlow(
                onRecordFirstClip: canRecord ? () async => recorded++ : null,
                onFinished: () => finished++,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> settle(WidgetTester t) async {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await t.pumpAndSettle();
  }

  /// Scrolls to [text] (big fonts push it below the fold), then taps it.
  Future<void> tap(WidgetTester t, String text) async {
    final f = find.text(text).last;
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  /// Welcome → quiz (answered or skipped) → Walk template.
  Future<void> toWhy(WidgetTester t, {bool skipQuiz = false}) async {
    await tap(t, 'Start');
    if (skipQuiz) {
      await tap(t, 'Skip');
      await tap(t, 'Skip');
    } else {
      await tap(t, 'Day 3');
      await tap(t, 'Continue');
      await tap(t, 'Too tired');
      await tap(t, 'Continue');
    }
    await tap(t, 'Walk');
    await tap(t, 'Continue'); // the edit sheet
  }

  testWidgets('the full flow creates the habit with the quiz answers', (
    t,
  ) async {
    await pump(t);
    expect(find.text('Built for the day you quit.'), findsOneWidget);
    await toWhy(t);
    await tap(t, 'Feel healthier');
    await tap(t, 'Continue');
    await tap(t, 'Morning');
    await tap(t, 'Continue');
    await settle(t);
    expect(
      find.text('You said day 3 gets you. Stick will be ready.'),
      findsOneWidget,
    );
    await tap(t, 'Got it');
    expect(find.text('On bad days, just put on your shoes'), findsOneWidget);
    await tap(t, 'I promise');
    await settle(t);

    final h = c.snapshot!.habit;
    expect(h.name, 'Walk');
    expect(h.tiny, 'Put on your shoes');
    expect(h.why, 'Feel healthier');
    expect(h.reminderMinutes, 7 * 60);
    expect(h.emoji, '🚶');
    expect(h.templateId, 'walk');
    expect(h.quizQuitDay, QuitDayAnswer.day3);
    expect(h.quizReason, QuitReason.tired);
    expect(sink.asked, 1);
    expect(finished, 1);
  });

  testWidgets(
    'full setup tracks onboarding steps in order with short_flow: false',
    (t) async {
      final analytics = FakeAnalytics();
      await pump(t, analytics: analytics);
      await toWhy(t);
      await tap(t, 'Feel healthier');
      await tap(t, 'Continue');
      await tap(t, 'Morning');
      await tap(t, 'Continue');
      await settle(t);
      await tap(t, 'Got it');
      await tap(t, 'I promise');
      await settle(t);

      final steps = analytics.events
          .where((e) => e.name == 'onboarding_step')
          .toList();
      expect(steps, [
        onboardingStep(OnboardingStepName.welcome, shortFlow: false),
        onboardingStep(OnboardingStepName.quitDay, shortFlow: false),
        onboardingStep(OnboardingStepName.reason, shortFlow: false),
        onboardingStep(OnboardingStepName.habit, shortFlow: false),
        onboardingStep(OnboardingStepName.why, shortFlow: false),
        onboardingStep(OnboardingStepName.reminder, shortFlow: false),
        onboardingStep(OnboardingStepName.wall, shortFlow: false),
        onboardingStep(OnboardingStepName.promise, shortFlow: false),
      ]);
      for (final e in analytics.events) {
        expect(propsAreSafe(e.props), isTrue, reason: '$e');
      }
    },
  );

  testWidgets('the wall and the promise use the quiz day', (t) async {
    await pump(t, canRecord: true);
    await tap(t, 'Start');
    await tap(t, 'Day 2');
    await tap(t, 'Continue');
    await tap(t, 'Skip');
    await tap(t, 'Walk');
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await settle(t);
    expect(find.textContaining('Day 2 is the'), findsOneWidget);
    await tap(t, 'Got it');
    expect(
      find.text('Say it out loud. Future you will hear it on day 2.'),
      findsOneWidget,
    );
    await tap(t, 'Skip recording');
    await settle(t);
    expect(c.snapshot!.current.quitTarget, 2);
  });

  testWidgets('why examples are stacked one per row, full width', (t) async {
    await pump(t);
    await toWhy(t);
    final rows =
        ['Feel healthier', 'Prove I can stick to something', 'Less stress'].map(
          (l) => t.getRect(
            find.ancestor(of: find.text(l), matching: find.byType(ChoiceCard)),
          ),
        );
    final r = rows.toList();
    expect(r[0].width, r[1].width);
    expect(r[1].width, r[2].width);
    expect(r[0].top, lessThan(r[1].top));
    expect(r[1].top, lessThan(r[2].top));
    await tap(t, 'Less stress');
    final card = t.widget<ChoiceCard>(
      find.ancestor(
        of: find.text('Less stress'),
        matching: find.byType(ChoiceCard),
      ),
    );
    expect(card.selected, isTrue);
    expect(find.text('Less stress'), findsNWidgets(2)); // field + card
  });

  testWidgets('quiz Continue waits for an answer', (t) async {
    await pump(t);
    await tap(t, 'Start');
    FilledButton cont() =>
        t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'));
    expect(cont().onPressed, isNull);
    await tap(t, 'Day 2');
    expect(cont().onPressed, isNotNull);
  });

  testWidgets('nothing is saved before the promise', (t) async {
    await pump(t);
    await toWhy(t);
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await settle(t);
    expect(find.text('Got it'), findsOneWidget);
    expect(c.needsSetup, isTrue);
  });

  testWidgets('back keeps what was typed and picked', (t) async {
    await pump(t);
    await toWhy(t);
    await t.enterText(find.byType(TextField), 'Head clear');
    await tap(t, 'Continue');
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    expect(find.text('Head clear'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    expect(find.text('Continue with 🚶 Walk'), findsOneWidget);
  });

  testWidgets('the system back button goes to the previous step', (t) async {
    await pump(t);
    await toWhy(t);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Pick your habit'), findsOneWidget);
  });

  testWidgets('skipping the quiz leaves the answers empty', (t) async {
    await pump(t);
    await toWhy(t, skipQuiz: true);
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await settle(t);
    expect(
      find.text('The first days are the hardest. Stick will be ready.'),
      findsOneWidget,
    );
    await tap(t, 'Got it');
    await tap(t, 'I promise');
    await settle(t);
    expect(c.snapshot!.habit.quizQuitDay, isNull);
    expect(c.snapshot!.habit.quizReason, isNull);
    expect(c.snapshot!.habit.reminderMinutes, 19 * 60);
  });

  testWidgets('a double tap does not reach the next step', (t) async {
    await pump(t);
    await toWhy(t);
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await settle(t);
    final at = t.getCenter(find.text('Got it'));
    await t.tapAt(at);
    await t.pump(const Duration(milliseconds: 60));
    await t.tapAt(at); // lands where "I promise" will be
    await settle(t);
    expect(find.text('Walk every day'), findsOneWidget);
    expect(c.needsSetup, isTrue);
  });

  testWidgets('a permission error does not block setup', (t) async {
    await pump(t, sinkThrows: true);
    await toWhy(t);
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await settle(t);
    await tap(t, 'Got it');
    await tap(t, 'I promise');
    await settle(t);
    expect(c.needsSetup, isFalse);
    expect(finished, 1);
  });

  testWidgets('record path: record once, then finish', (t) async {
    await pump(t, canRecord: true);
    await toWhy(t);
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await settle(t);
    await tap(t, 'Got it');
    expect(find.text('Skip recording'), findsOneWidget);
    await tap(t, 'I promise. Record it');
    await settle(t);
    expect(c.needsSetup, isFalse);
    expect(recorded, 1);
    expect(finished, 1);
  });

  testWidgets('skip recording still creates the habit', (t) async {
    await pump(t, canRecord: true);
    await toWhy(t);
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await settle(t);
    await tap(t, 'Got it');
    await tap(t, 'Skip recording');
    await settle(t);
    expect(c.needsSetup, isFalse);
    expect((recorded, finished), (0, 1));
  });

  testWidgets('2x text on a small phone does not overflow', (t) async {
    await pump(t, size: const Size(360, 640), textScale: 2);
    await tap(t, 'Start');
    expect(t.takeException(), isNull);
    expect(find.text('Continue').hitTestable(), findsOneWidget);
    await tap(t, 'Day 3');
    await tap(t, 'Continue');
    await tap(t, 'Too tired');
    await tap(t, 'Continue');
    await tap(t, 'Walk');
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await tap(t, 'Continue');
    await settle(t);
    await tap(t, 'Got it');
    expect(t.takeException(), isNull);
    expect(find.text('I promise').hitTestable(), findsOneWidget);
  });

  group('inside StickApp', () {
    Future<void> pumpApp(
      WidgetTester t, {
      String manufacturer = 'Google',
    }) async {
      db = db_.StickDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      sink = _Sink();
      c = StickController(
        repo: StickRepository(db),
        clock: () => DateTime(2026, 11, 20, 12),
        reminders: sink,
      );
      t.view.physicalSize = const Size(400, 860);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.runAsync(c.open);
      await t.pumpWidget(
        StickScope(
          controller: c,
          child: StickApp(manufacturer: () async => manufacturer),
        ),
      );
    }

    Future<void> finish(WidgetTester t) async {
      await toWhy(t);
      await tap(t, 'Continue');
      await tap(t, 'Continue');
      await settle(t);
      await tap(t, 'Got it');
      await tap(t, 'I promise');
      await settle(t);
      await settle(t);
    }

    testWidgets('finishing lands on Home at day 1', (t) async {
      await pumpApp(t);
      await finish(t);
      expect(find.text('Day 1'), findsOneWidget);
    });

    for (final brand in ['Xiaomi', 'Google']) {
      testWidgets('battery tip after setup only on listed brands ($brand)', (
        t,
      ) async {
        await pumpApp(t, manufacturer: brand);
        await finish(t);
        expect(
          find.text('Keep reminders working'),
          brand == 'Xiaomi' ? findsOneWidget : findsNothing,
        );
      });
    }

    testWidgets('the why step survives the keyboard and a big font', (t) async {
      await pumpApp(t);
      await toWhy(t);
      t.view.viewInsets = const FakeViewPadding(bottom: 400);
      addTearDown(t.view.resetViewInsets);
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('Why are you starting?'), findsOneWidget);
    });
  });

  group('short flow (a habit next to others)', () {
    /// Seeds a first habit, then opens the short flow as a pushed route.
    Future<void> pumpShort(
      WidgetTester t, {
      bool quiz = true,
      bool canRecord = false,
      Analytics analytics = const NoopAnalytics(),
    }) async {
      db = db_.StickDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      sink = _Sink();
      c = StickController(
        repo: StickRepository(db),
        clock: () => DateTime(2026, 11, 20, 12),
        reminders: sink,
        analytics: analytics,
      );
      finished = 0;
      recorded = 0;
      t.view.physicalSize = const Size(400, 860);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.runAsync(() async {
        await c.open();
        await c.createHabit(
          name: 'Walk',
          tiny: 'Walk 2 minutes',
          why: '',
          reminderMinutes: 7 * 60,
          quizQuitDay: quiz ? QuitDayAnswer.day3 : null,
          quizReason: quiz ? QuitReason.tired : null,
        );
      });
      await t.pumpWidget(
        StickScope(
          controller: c,
          child: MaterialApp(
            theme: stickTheme(),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (ctx) => SetupFlow(
                        copyFrom: c.habits.first,
                        onRecordFirstClip: canRecord
                            ? () async => recorded++
                            : null,
                        onFinished: () {
                          finished++;
                          Navigator.of(ctx).pop();
                        },
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    testWidgets('starts at the habit picker', (t) async {
      await pumpShort(t);
      expect(find.text('Built for the day you quit.'), findsNothing);
      expect(find.text('Pick your habit'), findsOneWidget);
    });

    testWidgets('creates the habit with the copied answers', (t) async {
      await pumpShort(t);
      await tap(t, 'Read');
      await tap(t, 'Continue'); // the edit sheet
      await tap(t, 'Continue'); // why
      expect(find.text('07:00'), findsOneWidget);
      await tap(t, 'Continue');
      await settle(t);
      expect(find.text('Got it'), findsNothing); // no wall screen
      expect(find.text('I promise I will'), findsOneWidget);
      await tap(t, 'I promise');
      await settle(t);
      expect(c.habits, hasLength(2));
      final h = c.habits.last;
      expect(h.name, 'Read');
      expect(h.quizQuitDay, QuitDayAnswer.day3);
      expect(h.quizReason, QuitReason.tired);
      expect(h.reminderMinutes, 7 * 60);
      expect(finished, 1);
    });

    testWidgets('a quiz-less first habit leaves the answers empty', (t) async {
      await pumpShort(t, quiz: false, canRecord: true);
      await tap(t, 'Read');
      await tap(t, 'Continue');
      await tap(t, 'Continue');
      await tap(t, 'Continue');
      await settle(t);
      expect(
        find.text(
          'Say it out loud. Future you will hear it on day '
          '${firstQuitTarget(null)}.',
        ),
        findsOneWidget,
      );
      await tap(t, 'Skip recording');
      await settle(t);
      expect(c.habits.last.quizQuitDay, isNull);
      expect(c.habits.last.quizReason, isNull);
    });

    testWidgets('system back on the first short step pops the route', (
      t,
    ) async {
      await pumpShort(t);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(SetupFlow), findsNothing);
      expect(c.habits, hasLength(1));
    });

    testWidgets('the back arrow on the first short step pops the route', (
      t,
    ) async {
      await pumpShort(t);
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      expect(find.byType(SetupFlow), findsNothing);
      expect(c.habits, hasLength(1));
    });

    testWidgets('back is blocked while saving', (t) async {
      await pumpShort(t);
      await tap(t, 'Read');
      await tap(t, 'Continue');
      await tap(t, 'Continue');
      await tap(t, 'Continue');
      await settle(t);
      sink.hold = Completer<void>();
      await t.tap(find.text('I promise'));
      await t.pump();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await t.binding.handlePopRoute();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(SetupFlow), findsOneWidget);
      expect(find.text('I promise I will'), findsOneWidget);
      sink.hold!.complete();
      await settle(t);
      expect(c.habits, hasLength(2));
    });

    testWidgets('short setup tracks onboarding steps with short_flow: true', (
      t,
    ) async {
      final analytics = FakeAnalytics();
      await pumpShort(t, analytics: analytics);
      await tap(t, 'Read');
      await tap(t, 'Continue');
      await tap(t, 'Continue');
      await tap(t, 'Continue');
      await settle(t);
      await tap(t, 'I promise');
      await settle(t);

      final steps = analytics.events
          .where((e) => e.name == 'onboarding_step')
          .toList();
      expect(steps, [
        onboardingStep(OnboardingStepName.habit, shortFlow: true),
        onboardingStep(OnboardingStepName.why, shortFlow: true),
        onboardingStep(OnboardingStepName.reminder, shortFlow: true),
        onboardingStep(OnboardingStepName.promise, shortFlow: true),
      ]);
      for (final e in analytics.events) {
        expect(propsAreSafe(e.props), isTrue, reason: '$e');
      }
    });
  });
}
