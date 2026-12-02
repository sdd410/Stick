import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/controller/stick_scope.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/analytics_events.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/domain/share_card.dart';
import 'package:stick/services/share_service.dart';
import 'package:stick/theme.dart';
import 'package:stick/ui/celebration/day14_screen.dart';

import '../support/fake_analytics.dart';
import '../support/fake_share_service.dart';

class _ThrowingShareService extends FakeShareService {
  @override
  Future<void> share(File png, String caption) async {
    throw StateError('share failed');
  }
}

class SeenController extends StickController {
  SeenController(db_.StickDatabase db, {super.analytics})
    : super(
        repo: StickRepository(db),
        clock: () => DateTime(2026, 11, 20, 12),
        reminders: NoopReminderSink(),
      );

  int seen = 0;
  @override
  Future<void> markDayFourteenSeen() async => seen++;
}

final walk = Habit(
  id: 1,
  name: 'Walk',
  tiny: null,
  why: 'x',
  reminderMinutes: 1140,
  createdAt: DateTime(2026, 11, 1),
  emoji: '🚶',
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  late SeenController c;
  late FakeShareService service;
  setUp(() {
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    c = SeenController(db);
    service = FakeShareService();
  });
  tearDown(() => db.close());

  Future<void> pump(WidgetTester t, {int? quitDay = 7}) async {
    await t.pumpWidget(
      StickScope(
        controller: c,
        child: MaterialApp(
          theme: stickTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => Day14Screen(
                        habit: walk,
                        text: shareTextFor(habit: walk, quitDay: quitDay),
                        service: service,
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  testWidgets('the card shows Day 14, the habit, the line and the handle', (
    t,
  ) async {
    await pump(t);
    expect(find.text('Day 14'), findsOneWidget);
    expect(find.text('S.'), findsOneWidget);
    expect(find.text('🚶 Walk'), findsOneWidget);
    expect(
      find.text('I used to quit on day 7. Not this time.'),
      findsOneWidget,
    );
    expect(find.text('@th3_on3guy'), findsOneWidget);
    expect(find.text('Share to Instagram'), findsOneWidget);
    expect(find.text('Save image'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
  });

  testWidgets('the card is 360x640 so it renders at 1080x1920', (t) async {
    await pump(t);
    final box = t.renderObject<RenderBox>(find.byKey(day14CardKey));
    expect(box.size, const Size(360, 640));
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find
          .ancestor(
            of: find.byKey(day14CardKey),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    final image = await t.runAsync(
      () => boundary.toImage(pixelRatio: ShareService.pixelRatio),
    );
    expect([image!.width, image.height], [1080, 1920]);
    image.dispose();
  });

  testWidgets('Share copies the caption and shows the snackbar', (t) async {
    await pump(t, quitDay: null);
    await t.tap(find.text('Share to Instagram'));
    await t.pumpAndSettle();
    expect(service.renders, 1);
    expect(service.shared, [
      '14 days of Walk. Most people quit by day 3. '
          'Built with Stick by @th3_on3guy #stickapp',
    ]);
    expect(find.text('Caption copied: paste it in Instagram'), findsOneWidget);
    expect(c.seen, 0);
  });

  testWidgets('Save image saves through the service', (t) async {
    await pump(t);
    await t.tap(find.text('Save image'));
    await t.pumpAndSettle();
    expect(service.saves, 1);
    expect(find.text('Image saved'), findsOneWidget);
  });

  testWidgets('Not now marks it seen', (t) async {
    await pump(t);
    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    expect(find.byType(Day14Screen), findsNothing);
    expect(c.seen, 1);
  });

  testWidgets('back marks it seen too', (t) async {
    await pump(t);
    final nav = t.state<NavigatorState>(find.byType(Navigator));
    nav.maybePop();
    await t.pumpAndSettle();
    expect(find.byType(Day14Screen), findsNothing);
    expect(c.seen, 1);
  });

  testWidgets('sharing tracks share_card_shared {kind: day14}', (t) async {
    final analytics = FakeAnalytics();
    c = SeenController(db, analytics: analytics);
    await t.runAsync(c.open);
    await pump(t);
    await t.tap(find.text('Share to Instagram'));
    await t.pumpAndSettle();
    expect(analytics.events, [shareCardShared(ShareKind.day14)]);
    for (final e in analytics.events) {
      expect(propsAreSafe(e.props), isTrue, reason: '$e');
    }
  });

  testWidgets('share error does not track share_card_shared', (t) async {
    final analytics = FakeAnalytics();
    c = SeenController(db, analytics: analytics);
    await t.runAsync(c.open);
    service = _ThrowingShareService();
    await pump(t);
    await t.tap(find.text('Share to Instagram'));
    await t.pumpAndSettle();
    expect(analytics.events, isEmpty);
  });
}
