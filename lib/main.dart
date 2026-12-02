import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import 'app.dart' show openReplayFromNotification;
import 'config.dart';
import 'lifecycle.dart';
import 'controller/stick_controller.dart';
import 'data/database.dart';
import 'data/repository.dart';
import 'domain/entitlement.dart';
import 'domain/reminder_planner.dart' show parseReplayPayload;
import 'services/analytics.dart';
import 'services/clip_files.dart';
import 'services/clip_recorder.dart';
import 'services/notification_service.dart';
import 'services/pro_service.dart';
import 'services/purchase_store.dart';
import 'services/splash_gate.dart';
import 'services/widget_bridge.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only. No landscape layout.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  // Listen for "splash gone" before the first frame can trigger it.
  final splash = AndroidSplashGate();
  final files = ClipFiles(await getApplicationDocumentsDirectory());
  var appVersion = '';
  try {
    appVersion = (await PackageInfo.fromPlatform()).version;
  } catch (e) {
    debugPrint('PackageInfo failed: $e');
  }
  final analytics = analyticsFor(posthogKey);
  final notifications = NotificationService();
  final controller = StickController(
    repo: StickRepository(StickDatabase()),
    clock: DateTime.now,
    reminders: notifications,
    clipFiles: files,
    widgets: const HomeWidgetSink(),
    analytics: analytics,
    appVersion: appVersion,
  );
  final pro = ProService(
    store: PlayPurchaseStore(
      // Play does not say which base plan a subscription is on.
      subscriptionPlanHint: () => switch (controller.entitlement.source) {
        ProSource.yearly => ProPlan.yearly,
        ProSource.monthly => ProPlan.monthly,
        _ => null,
      },
    ),
    controller: controller,
  );
  // Show the first frame right away and load behind the logo intro, so the
  // system splash does not wait for the database and the reminders.
  final ready = () async {
    try {
      await notifications.init((payload) {
        final replay = parseReplayPayload(payload);
        if (replay != null) {
          openReplayFromNotification(files, habitId: replay.habitId);
        }
      });
    } catch (e) {
      // Reminders are best effort; the app still works without them.
      debugPrint('notification init failed: $e');
    }
    try {
      await controller.open();
    } catch (e) {
      // The app shows a retry screen (controller.loadError).
      debugPrint('initial open failed: $e');
      return;
    }
    try {
      await pro.refresh();
    } catch (e) {
      debugPrint('Pro check failed: $e');
    }
  }();
  runApp(
    StickLifecycle(
      controller: controller,
      files: files,
      recorder: DeviceClipRecorder(),
      launchPayload: notifications.launchPayload,
      ready: ready,
      splash: splash,
      pro: pro,
      widgetLaunch: HomeWidget.initiallyLaunchedFromHomeWidget,
      widgetClicks: HomeWidget.widgetClicked,
      wrapApp: analytics is PostHogAnalytics
          ? (app) => ValueListenableBuilder<bool>(
              valueListenable: analytics.ready,
              builder: (_, isSetUp, child) =>
                  isSetUp ? PostHogWidget(child: child!) : child!,
              child: app,
            )
          : null,
    ),
  );
}
