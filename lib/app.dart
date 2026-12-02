import 'package:flutter/material.dart';

import 'controller/stick_scope.dart';
import 'domain/analytics_events.dart';
import 'domain/battery_tip.dart';
import 'domain/habit_access.dart';
import 'services/clip_files.dart';
import 'services/device_info.dart';
import 'services/splash_gate.dart';

import 'package:permission_handler/permission_handler.dart';

import 'services/clip_recorder.dart';
import 'domain/models.dart';
import 'domain/replay_rules.dart';
import 'domain/tiers.dart';
import 'theme.dart';
import 'ui/replay/clip_list_screen.dart';
import 'ui/replay/clip_player.dart';
import 'ui/replay/replay_screen.dart';
import 'ui/contact/talk_screen.dart';
import 'ui/habits/nudge_screen.dart';
import 'ui/home/home_screen.dart';
import 'ui/intro/logo_intro.dart';
import 'ui/pro/pro_screen.dart';
import 'ui/history/heat_map_screen.dart';
import 'ui/progress/progress_screen.dart';
import 'ui/record/record_screen.dart';
import 'ui/settings/battery_tip_card.dart';
import 'ui/settings/settings_screen.dart';
import 'ui/setup/setup_flow.dart';
import 'ui/shell/home_shell.dart';
import 'ui/timer/tiny_timer_screen.dart';

/// Opens the story-style replay. Task 10 (notification) and Task 12 (fresh
/// start) call this. Pass [clips] to play specific ones instead of the pick.
Future<void> openReplay(
  BuildContext context, {
  required ClipFiles files,
  required ReplaySource source,
  String? headline,
  List<Clip>? clips,
  ClipPlayerFactory playerFactory = videoPlayerClipPlayer,
}) async {
  final chosen =
      clips ??
      selectReplayClips(StickScope.of(context).snapshot?.clips ?? const []);
  if (chosen.isEmpty) return;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ReplayScreen(
        clips: chosen,
        files: files,
        source: source,
        headline: headline,
        playerFactory: playerFactory,
      ),
    ),
  );
}

/// Opens History (Pro) on [habitId], or the selected habit. Callers check
/// Pro first.
Future<void> openHistory(BuildContext context, {int? habitId}) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => HeatMapScreen(habitId: habitId)),
    );

/// Opens "Talk to the developer". Settings, the Pro screen and the wall
/// screen use it.
void openTalkToDeveloper(BuildContext context) {
  Navigator.of(context)
      .push<void>(MaterialPageRoute(builder: (_) => const TalkScreen()));
}

/// Opens the Pro screen, with [highlight] in bold when a locked feature
/// opened it. Needs a ProScope above the navigator.
Future<void> openPro(BuildContext context, {Feature? highlight}) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ProScreen(highlight: highlight)),
    );

/// Headline over the Day 1 message the goal-hopping nudge plays.
const nudgeReplayHeadline = 'Day 1 you said this.';

/// Settings → "Add a habit". Without Pro it opens the Pro screen. With Pro,
/// a habit still below day 14 gets the goal-hopping nudge first; then the
/// setup flow runs as a route and pops back with the new habit selected.
/// [onShowHome] runs after a habit was added or the user chose to keep going.
Future<void> openAddHabit(
  BuildContext context, {
  ClipFiles? files,
  Future<void> Function()? onRecordFirstClip,
  VoidCallback? onShowHome,
}) async {
  final c = StickScope.of(context);
  if (!canUse(Feature.multipleHabits, c.entitlement)) {
    return openPro(context, highlight: Feature.multipleHabits);
  }
  final nav = Navigator.of(context);
  final nudge = nudgeHabit(c.habits, c.homes);
  if (nudge != null) {
    final dayOne = c
        .snapshotOf(nudge.id)
        ?.clips
        .where((clip) => clip.dayNumber == 1)
        .firstOrNull;
    final addAnyway = await nav.push<bool>(
      MaterialPageRoute(
        builder: (ctx) => NudgeScreen(
          habit: nudge,
          dayNumber: c.homes[nudge.id]!.dayNumber,
          dayOneClip: dayOne,
          onPlayClip: files == null
              ? null
              : (clip) => openReplay(
                  ctx,
                  files: files,
                  source: ReplaySource.list,
                  clips: [clip],
                  headline: nudgeReplayHeadline,
                ),
          onKeepGoing: () => Navigator.of(ctx).pop(false),
          onAddAnyway: () => Navigator.of(ctx).pop(true),
        ),
      ),
    );
    if (addAnyway == null) return; // Back: stay where they were.
    if (!addAnyway) {
      await c.selectHabit(nudge.id);
      onShowHome?.call();
      return;
    }
  }
  await nav.push<void>(
    MaterialPageRoute(
      builder: (ctx) => SetupFlow(
        copyFrom: firstHabit(c.habits),
        onRecordFirstClip: onRecordFirstClip,
        onFinished: () {
          Navigator.of(ctx).pop();
          onShowHome?.call();
        },
      ),
    ),
  );
}

/// Lets a notification tap open screens without a BuildContext.
final navigatorKey = GlobalKey<NavigatorState>();

/// Keeps the [MaterialApp] element mounted across [wrapApp] wrapper swaps
/// (for example when [PostHogWidget] mounts after async startup).
final _materialAppKey = GlobalKey();

Widget _identity(Widget app) => app;

/// Bumped by a home-screen widget tap that asks for Home (the card design);
/// the root then switches to the Home tab.
final homeRequests = ValueNotifier<int>(0);

/// Opens the replay from a tapped "paused" reminder. [habitId] (from a
/// `replay:<id>` payload) selects that habit first, if it exists and is not
/// archived, so its own messages play. Does nothing if there is no navigator
/// yet or no clips.
Future<void> openReplayFromNotification(
  ClipFiles files, {
  int? habitId,
  ClipPlayerFactory playerFactory = videoPlayerClipPlayer,
}) async {
  final ctx = navigatorKey.currentContext;
  if (ctx == null || !ctx.mounted) return;
  final c = StickScope.of(ctx);
  if (habitId != null &&
      c.homes.containsKey(habitId) &&
      c.selectedHabitId != habitId) {
    await c.selectHabit(habitId);
  }
  if (!ctx.mounted) return;
  await openReplay(
    ctx,
    files: files,
    source: ReplaySource.notification,
    playerFactory: playerFactory,
  );
}

class StickApp extends StatelessWidget {
  const StickApp({
    super.key,
    this.recorder,
    this.files,
    this.manufacturer = readDeviceManufacturer,
    this.openSystemSettings = openAppSettings,
    this.showIntro = false,
    this.splash,
    this.wrapApp = _identity,
  });

  /// Lets the intro wait for Android's splash and match the icon shape.
  final SplashGate? splash;

  /// Plays the logo intro once when the app starts (main sets it; tests
  /// leave it off).
  final bool showIntro;

  /// Injectable so tests never touch the platform channel.
  final Future<String> Function() manufacturer;
  final OpenSystemSettings openSystemSettings;

  /// Null hides recording (tests that do not care about it).
  final ClipRecorder? recorder;
  final ClipFiles? files;

  /// Wraps the root [MaterialApp] (e.g. with [PostHogWidget] in production).
  final Widget Function(Widget app) wrapApp;

  @override
  Widget build(BuildContext context) {
    return wrapApp(
      MaterialApp(
        key: _materialAppKey,
        navigatorKey: navigatorKey,
        title: 'Stick',
        debugShowCheckedModeBanner: false,
        theme: stickTheme(),
        home: _Root(
          showIntro: showIntro,
          splash: splash,
          recorder: recorder,
          files: files,
          manufacturer: manufacturer,
          openSystemSettings: openSystemSettings,
        ),
      ),
    );
  }
}

class _Root extends StatefulWidget {
  const _Root({
    required this.showIntro,
    this.splash,
    this.recorder,
    this.files,
    required this.manufacturer,
    required this.openSystemSettings,
  });

  final ClipRecorder? recorder;
  final ClipFiles? files;
  final Future<String> Function() manufacturer;
  final OpenSystemSettings openSystemSettings;
  final bool showIntro;
  final SplashGate? splash;

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  // Once per process: the state lives as long as the app does.
  late bool _introDone = !widget.showIntro;

  // Setup stays on screen after the habit exists, for the optional first clip.
  bool _inSetup = false;

  /// The selected bottom tab (0 = Home).
  final _tab = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    homeRequests.addListener(_showHome);
  }

  void _showHome() => _tab.value = 0;

  @override
  void dispose() {
    homeRequests.removeListener(_showHome);
    _tab.dispose();
    super.dispose();
  }

  // Buttons whose pushed screen is still open; a second tap is ignored.
  final _open = <String>{};

  Future<void> _once(String key, Future<void> Function() push) async {
    if (!_open.add(key)) return;
    try {
      await push();
    } finally {
      _open.remove(key);
    }
  }

  bool get _canRecord => widget.recorder != null && widget.files != null;

  Future<void> _openRecord() => _once(
    'record',
    () => Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            RecordScreen(recorder: widget.recorder!, files: widget.files!),
      ),
    ),
  );

  /// The 2-minute tiny-version timer; finishing it checks the day in.
  Future<void> _openTimer(Future<void> Function() checkIn) =>
      _once('timer', () {
        final c = StickScope.of(context);
        final habit = c.snapshot?.habit;
        if (habit == null) return Future<void>.value();
        final t = habit.tiny?.trim();
        return Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => TinyTimerScreen(
              emoji: habit.emoji,
              name: habit.name,
              tinyText: (t == null || t.isEmpty) ? 'Show up for 2 minutes' : t,
              onComplete: checkIn,
            ),
          ),
        );
      });

  /// Once, right after setup, on phones that kill background reminders.
  Future<void> _maybeShowBatteryTip() async {
    String maker;
    try {
      maker = await widget.manufacturer();
    } catch (_) {
      return;
    }
    final tip = batteryTipFor(maker);
    final ctx = navigatorKey.currentContext;
    if (tip == null || ctx == null || !ctx.mounted) return;
    await showBatteryTipDialog(
      ctx,
      tip: tip,
      openSystemSettings: widget.openSystemSettings,
    );
  }

  void _retry() {
    StickScope.of(context)
        .open()
        .catchError((Object e) => debugPrint('retry open failed: $e'));
  }

  @override
  Widget build(BuildContext context) {
    final c = StickScope.of(context);
    if (!_introDone) {
      return LogoIntro(
        splash: widget.splash,
        // Hold the logo until the first load is done (or failed).
        waiting: !c.loaded && c.loadError == null,
        onDone: () => setState(() => _introDone = true),
      );
    }
    if (!c.loaded) {
      if (c.loadError != null) return _LoadErrorScreen(onRetry: _retry);
      return const Scaffold();
    }
    if (c.needsSetup) _inSetup = true;
    if (_inSetup) {
      return SetupFlow(
        onRecordFirstClip: _canRecord ? _openRecord : null,
        onFinished: () {
          _tab.value = 0;
          setState(() => _inSetup = false);
          _maybeShowBatteryTip();
        },
      );
    }
    final files = widget.files;
    // A read-only habit takes no new messages.
    final selected = c.selectedHabitId;
    final canAdd = _canRecord && (selected == null || !c.isReadOnly(selected));
    void replay(ReplaySource source) {
      if (files != null) openReplay(context, files: files, source: source);
    }

    return HomeShell(
      tab: _tab,
      home: HomeScreen(
        onOpenProgress: () => _tab.value = 1,
        onOpenHistory: () =>
            _once('history', () => openHistory(context, habitId: selected)),
        onOpenTimer: _openTimer,
        onAddMessage: canAdd ? _openRecord : null,
        onPlayReplay: files == null ? null : () => replay(ReplaySource.home),
      ),
      progress: ProgressScreen(
        onOpenReplay: files == null ? null : () => replay(ReplaySource.home),
        onOpenHistory: () => _once('history', () => openHistory(context)),
        onBack: () => _tab.value = 0,
      ),
      messages: ClipListScreen(
        onPlay: (clip) {
          if (files != null) {
            openReplay(
              context,
              files: files,
              source: ReplaySource.list,
              clips: [clip],
            );
          }
        },
        onPlayAll: files == null ? null : () => replay(ReplaySource.list),
        onAddMessage: canAdd ? _openRecord : null,
      ),
      settings: SettingsScreen(
        readManufacturer: widget.manufacturer,
        openSystemSettings: widget.openSystemSettings,
        onPlayReplay: files == null
            ? null
            : (headline) => openReplay(
                context,
                files: files,
                source: ReplaySource.home,
                headline: headline,
              ),
        files: files,
        onRecordFirstClip: _canRecord ? _openRecord : null,
        onShowHome: () => _tab.value = 0,
      ),
    );
  }
}

/// Shown when the first load failed, so the launch is never a blank screen.
class _LoadErrorScreen extends StatelessWidget {
  const _LoadErrorScreen({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Something went wrong. Try again',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    ),
  );
}
