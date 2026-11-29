import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/theme.dart';
import 'package:stick/ui/replay/clip_player.dart';
import 'package:stick/ui/replay/voice_card.dart';

Clip voice({int day = 5, int attempt = 2}) => Clip(
  id: 1,
  type: ClipType.voice,
  path: '1.m4a',
  recordedAt: DateTime(2026, 11, 12),
  dayNumber: day,
  durationMs: 15000,
  attempt: attempt,
);

void main() {
  Future<ValueNotifier<ClipProgress>> pump(
    WidgetTester t,
    Clip clip, {
    ClipProgress progress = const ClipProgress(),
    bool reduceMotion = false,
  }) async {
    final p = ValueNotifier(progress);
    await t.pumpWidget(
      MaterialApp(
        theme: stickTheme(),
        home: Builder(
          builder: (ctx) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(disableAnimations: reduceMotion),
            child: Scaffold(
              body: VoiceCard(clip: clip, progress: p),
            ),
          ),
        ),
      ),
    );
    await t.pump();
    return p;
  }

  testWidgets('shows the number, label and meta', (t) async {
    await pump(t, voice());
    expect(find.text('5'), findsOneWidget);
    expect(find.text('DAY FIVE YOU'), findsOneWidget);
    expect(find.text('12 NOV · ATTEMPT 2'), findsOneWidget);
  });

  testWidgets('shows time from progress', (t) async {
    final p = await pump(
      t,
      voice(),
      progress: const ClipProgress(
        position: Duration(seconds: 7),
        duration: Duration(seconds: 15),
      ),
    );
    expect(find.text('0:07 / 0:15'), findsOneWidget);
    p.value = const ClipProgress();
    await t.pump();
    expect(find.text('0:00 / 0:00'), findsOneWidget);
  });

  testWidgets('3-digit day fits a small screen', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await pump(t, voice(day: 120));
    expect(t.takeException(), isNull);
    expect(find.text('DAY 120 YOU'), findsOneWidget);
  });

  testWidgets('fits a landscape phone without overflow', (t) async {
    t.view.physicalSize = const Size(640, 360);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await pump(t, voice(day: 120));
    expect(t.takeException(), isNull);
  });

  testWidgets('fits with large system text', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(t, voice());
    expect(t.takeException(), isNull);
  });

  testWidgets('bars still when reduce motion is on', (t) async {
    await pump(
      t,
      voice(),
      progress: const ClipProgress(playing: true),
      reduceMotion: true,
    );
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('bars animate while playing and stop when paused', (t) async {
    final p = await pump(
      t,
      voice(),
      progress: const ClipProgress(playing: true),
    );
    expect(t.hasRunningAnimations, isTrue);
    p.value = const ClipProgress();
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
  });
}
