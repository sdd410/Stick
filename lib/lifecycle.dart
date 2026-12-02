import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'controller/pro_scope.dart';
import 'controller/stick_controller.dart';
import 'controller/stick_scope.dart';
import 'domain/reminder_planner.dart' show parseReplayPayload;
import 'domain/tiers.dart';
import 'services/clip_files.dart';
import 'services/clip_recorder.dart';
import 'services/pro_service.dart';
import 'services/splash_gate.dart';
import 'services/widget_bridge.dart';
import 'ui/replay/clip_player.dart';

/// Hosts the app: re-opens (reload + reschedule) whenever it returns to the
/// foreground, and acts on the reminder that launched it.
class StickLifecycle extends StatefulWidget {
  const StickLifecycle({
    super.key,
    required this.controller,
    required this.files,
    required this.recorder,
    required this.launchPayload,
    this.playerFactory = videoPlayerClipPlayer,
    this.ready,
    this.splash,
    this.pro,
    this.widgetLaunch,
    this.widgetClicks,
    this.wrapApp,
  });

  /// The home-screen widget tap that launched the app (`stick://pro` opens
  /// the Pro screen), and taps while it runs. Null in tests.
  final Future<Uri?> Function()? widgetLaunch;
  final Stream<Uri?>? widgetClicks;

  /// Checks Play on resume and backs the Pro screen. Null leaves Pro out
  /// (tests that do not care about it).
  final ProService? pro;

  /// See [StickApp.splash].
  final SplashGate? splash;

  /// Completes once the first load is done (main loads behind the intro
  /// instead of before the first frame). Null means already loaded.
  final Future<void>? ready;

  final StickController controller;
  final ClipFiles files;
  final ClipRecorder recorder;

  /// Payload of the notification that launched the app, or null.
  final Future<String?> Function() launchPayload;
  final ClipPlayerFactory playerFactory;
  final Widget Function(Widget app)? wrapApp;

  @override
  State<StickLifecycle> createState() => _StickLifecycleState();
}

class _StickLifecycleState extends State<StickLifecycle>
    with WidgetsBindingObserver {
  StreamSubscription<Uri?>? _widgetClicks;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _widgetClicks = widget.widgetClicks?.listen(
      _onWidgetUri,
      onError: (Object e) => debugPrint('widget click failed: $e'),
    );
    // Launched by tapping a reminder: act once the navigator exists.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await widget.ready;
        final replay = parseReplayPayload(await widget.launchPayload());
        if (replay != null) {
          await openReplayFromNotification(
            widget.files,
            habitId: replay.habitId,
            playerFactory: widget.playerFactory,
          );
        }
      } catch (e) {
        debugPrint('launch from notification failed: $e');
      }
      try {
        final launch = widget.widgetLaunch;
        if (launch != null) await _onWidgetUri(await launch());
      } catch (e) {
        debugPrint('launch from widget failed: $e');
      }
    });
  }

  Future<void> _onWidgetUri(Uri? uri) async {
    if (isHomeWidgetUri(uri)) {
      // The card design: show its habit on Home.
      await widget.ready;
      final c = widget.controller;
      final id = homeHabitOf(uri);
      if (id != null && c.selectedHabitId != id && c.canCheckIn(id)) {
        await c.selectHabit(id);
      }
      homeRequests.value++;
      return;
    }
    if (!isProWidgetUri(uri)) return;
    await widget.ready;
    final ctx = navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    await openPro(ctx, highlight: Feature.homeWidget);
  }

  @override
  void dispose() {
    _widgetClicks?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller
          .open()
          .then((_) => widget.pro?.refresh())
          .catchError((Object e) => debugPrint('open on resume failed: $e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = StickApp(
      recorder: widget.recorder,
      files: widget.files,
      showIntro: true,
      splash: widget.splash,
      wrapApp: widget.wrapApp ?? _identity,
    );
    final pro = widget.pro;
    return StickScope(
      controller: widget.controller,
      child: pro == null ? app : ProScope(service: pro, child: app),
    );
  }
}

Widget _identity(Widget app) => app;
