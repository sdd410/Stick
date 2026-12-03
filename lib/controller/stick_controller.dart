import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../data/repository.dart';
import '../config.dart';
import '../domain/analytics_events.dart' hide freshStart;
import '../domain/analytics_events.dart' as events show freshStart;
import '../domain/day_clock.dart';
import '../domain/entitlement.dart';
import '../domain/habit_access.dart' as access;
import '../domain/habit_engine.dart';
import '../domain/models.dart';
import '../domain/onboarding.dart';
import '../domain/tiers.dart';
import '../services/analytics.dart';
import '../services/clip_files.dart';
import '../services/widget_bridge.dart';

abstract class ReminderSink {
  /// [habits] holds only the habits that should get reminders; each one's
  /// index is its notification slot.
  Future<void> reschedule(List<Snapshot> habits, DateTime now);
  Future<bool> requestPermission();
}

/// Stand-in until the real notification sink exists.
class NoopReminderSink implements ReminderSink {
  @override
  Future<void> reschedule(List<Snapshot> habits, DateTime now) async {}

  @override
  Future<bool> requestPermission() async => false;
}

class StickController extends ChangeNotifier {
  StickController({
    required StickRepository repo,
    required Clock clock,
    required ReminderSink reminders,
    ClipFiles? clipFiles,
    WidgetSink widgets = const NoopWidgetSink(),
    Analytics analytics = const NoopAnalytics(),
    String appVersion = 'test',
    bool allPro = allProBuild,
  }) : _repo = repo,
       _clock = clock,
       _reminders = reminders,
       _clipFiles = clipFiles,
       _widgets = widgets,
       _analytics = analytics,
       _appVersion = appVersion,
       _allPro = allPro;

  final StickRepository _repo;
  final Clock _clock;
  final ReminderSink _reminders;
  final ClipFiles? _clipFiles;
  final WidgetSink _widgets;
  final Analytics _analytics;
  final String _appVersion;
  final bool _allPro;
  bool _analyticsStarted = false;
  final Set<(int, DayKey)> _shownRescues = {};
  List<String> _widgetKinds = const [];
  Flags _flags = const Flags(homeStyle: HomeStyle.bigNumber);

  List<Habit> _habits = const [];
  final Map<int, Snapshot> _snapshots = {};
  final Map<int, HomeState> _homes = {};
  final Map<int, Snapshot> _archived = {};
  int? _selected;

  /// A read-only habit the user picked from the switcher to look at. Only
  /// then may the selection rest on a habit that can't be checked into.
  int? _viewing;
  bool _loaded = false;
  Object? _loadError;

  /// Every habit, archived ones included, in order.
  List<Habit> get habits => _habits;

  /// One home state per non-archived habit.
  Map<int, HomeState> get homes => Map.unmodifiable(_homes);

  int? get selectedHabitId => _selected;

  /// The selected habit's snapshot and home state.
  Snapshot? get snapshot => _selected == null ? null : _snapshots[_selected];
  HomeState? get home => _selected == null ? null : _homes[_selected];

  /// Any habit's snapshot, archived ones included (for the history).
  Snapshot? snapshotOf(int habitId) =>
      _snapshots[habitId] ?? _archived[habitId];

  /// The stored Pro result with the offline rules applied.
  Entitlement get entitlement => effectiveEntitlement(
    stored: Entitlement(
      source: _flags.proSource,
      checkedAt: _flags.proCheckedAt,
    ),
    now: _clock(),
    allPro: _allPro,
  );

  /// Habits that can be checked into: all live ones with Pro, else one.
  Set<int> get usableHabitIds => access.usableHabitIds(
    habits: _habits,
    entitlement: entitlement,
    freeHabitId: _flags.freeHabitId,
  );

  /// A free user (Pro ended) with 2 or more live habits who still has the
  /// one change of usable habit.
  bool get canSwitchFreeHabit =>
      !entitlement.isPro &&
      !_flags.freeSwitchUsed &&
      _habits.where((h) => !h.archived).length >= 2;

  /// False when archiving [habitId] would be a second free switch: without
  /// Pro, the usable habit, the switch spent, other live habits around.
  bool canArchive(int habitId) {
    if (entitlement.isPro) return true;
    final live = _habits.where((h) => !h.archived).length;
    if (live < 2 || !usableHabitIds.contains(habitId)) return true;
    return !_flags.freeSwitchUsed;
  }

  bool canCheckIn(int habitId) => usableHabitIds.contains(habitId);

  /// A live habit that Pro ending made read-only.
  bool isReadOnly(int habitId) =>
      _homes.containsKey(habitId) && !canCheckIn(habitId);

  /// True when the selected habit exists and can't be changed.
  bool get _selectedReadOnly => _selected != null && isReadOnly(_selected!);

  /// Habits that get reminders: the usable ones.
  Set<int> get remindedHabitIds => usableHabitIds;

  /// False until the first load finishes, so the UI never flashes setup.
  bool get loaded => _loaded;
  bool get needsSetup => _loaded && _selected == null;

  /// The error of the last [open] that failed, or null. Cleared by the next
  /// successful [open]. The UI shows a retry screen while not [loaded].
  Object? get loadError => _loadError;

  DayKey get _today => dayKeyOf(_clock());

  /// Today's day key (days start at 3 am).
  DayKey get today => _today;

  Future<void> _load() async {
    final habits = await _repo.habits();
    final flags = await _repo.flags();
    final snapshots = <int, Snapshot>{};
    final archived = <int, Snapshot>{};
    final homes = <int, HomeState>{};
    final files = _clipFiles;
    for (final h in habits) {
      var s = await _repo.load(h.id);
      if (s == null) continue;
      if (files != null) {
        // Rows hold paths relative to the clip root; the app works with
        // absolute ones.
        s = s.withClips([
          for (final c in s.clips) c.copyWith(path: files.resolve(c.path)),
        ]);
      }
      if (h.archived) {
        archived[h.id] = s;
        continue;
      }
      snapshots[h.id] = s;
      homes[h.id] = _compute(s);
    }
    final wanted = flags.selectedHabitId;
    _habits = habits;
    _flags = flags;
    _snapshots
      ..clear()
      ..addAll(snapshots);
    _archived
      ..clear()
      ..addAll(archived);
    _homes
      ..clear()
      ..addAll(homes);
    // A stale or archived selection falls back to a live habit, so a user
    // with habits never lands on setup. A read-only selection also moves to
    // the usable habit, unless the user picked it to look at.
    final usable = usableHabitIds;
    final keep =
        snapshots.containsKey(wanted) &&
        (usable.contains(wanted) || wanted == _viewing);
    _selected = keep
        ? wanted
        : snapshots.keys.where(usable.contains).firstOrNull ??
              snapshots.keys.firstOrNull;
  }

  HomeState _compute(Snapshot s) {
    return computeHomeState(
      habit: s.habit,
      attempt: s.current,
      previous: previousForQuitDay(s.ended),
      checkIns: s.currentCheckIns,
      clips: s.clips,
      flags: s.flags,
      today: _today,
    );
  }

  Future<void> _queue = Future<void>.value();

  /// Runs [op] after every earlier operation finished, so loads and writes
  /// never interleave. A failed op does not block the ones after it.
  Future<T> _run<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Reminders are best effort: a failing sink must never block the UI.
  Future<void> _reschedule() async {
    try {
      final ids = remindedHabitIds;
      await _reminders.reschedule([
        for (final h in _habits)
          if (ids.contains(h.id) && _snapshots[h.id] != null) _snapshots[h.id]!,
      ], _clock());
    } catch (e, st) {
      debugPrint('Reminder reschedule failed: $e\n$st');
    }
  }

  /// The home-screen widget is best effort too.
  Future<void> _pushWidget() async {
    try {
      await _widgets.push(
        widgetPayloadFor(
          habits: _habits,
          homes: _homes,
          usable: usableHabitIds,
          pro: canUse(Feature.homeWidget, entitlement),
          today: _today,
          checkIns: {
            for (final e in _snapshots.entries)
              e.key: [for (final c in e.value.currentCheckIns) c.day],
          },
        ),
      );
    } catch (e, st) {
      debugPrint('Widget update failed: $e\n$st');
    }
  }

  void _track(AnalyticsEvent e) {
    if (!_flags.shareUsage) return;
    try {
      unawaited(
        _analytics.track(e).catchError((Object err) {
          debugPrint('Analytics track failed: $err');
        }),
      );
    } catch (err) {
      debugPrint('Analytics track failed: $err');
    }
  }

  /// Fire-and-forget event tracking for UI moments (no-op while disabled).
  void track(AnalyticsEvent e) => _track(e);

  void _updateSuperProps() {
    if (!_flags.shareUsage) return;
    final props = <String, Object>{
      'app_version': _appVersion,
      'is_pro': entitlement.isPro,
      'habit_count': _habits.where((h) => !h.archived).length,
      'home_style': _flags.homeStyle.name,
      'check_in_mode': _flags.checkInMode.name,
      'widget_kinds': _widgetKinds,
    };
    try {
      unawaited(
        _analytics.setSuperProps(props).catchError((Object err) {
          debugPrint('Analytics setSuperProps failed: $err');
        }),
      );
    } catch (err) {
      debugPrint('Analytics setSuperProps failed: $err');
    }
  }

  Future<void> _refresh() async {
    try {
      await _load();
      _loaded = true;
      await _reschedule();
      await _pushWidget();
      _updateSuperProps();
    } finally {
      notifyListeners();
    }
  }

  /// Makes rows and files agree: drops rows whose file is gone and, only on
  /// the first open (no recording can be pending then), files with no row.
  Future<void> _sweepClips({required bool orphans}) async {
    final files = _clipFiles;
    if (files == null) return;
    try {
      final kept = <String>{};
      for (final c in await _repo.allClips()) {
        final path = files.resolve(c.path);
        if (await files.exists(path)) {
          kept.add(p.normalize(path));
        } else {
          await _repo.deleteClip(c.id);
        }
      }
      if (orphans) {
        for (final f in files.listFiles()) {
          if (!kept.contains(f)) await files.delete(f);
        }
      }
    } catch (e) {
      debugPrint('Clip sweep failed: $e');
    }
  }

  Future<void> _syncUsageId() async {
    if (!_flags.shareUsage) return;
    try {
      final pending = _flags.analyticsResetPending;
      if (pending) {
        await _analytics.resetId();
      }
      final id = await _analytics.anonymousId();
      if (id != null &&
          id.isNotEmpty &&
          (id != _flags.analyticsId || pending)) {
        final next = (await _repo.flags()).copyWith(
          analyticsId: id,
          analyticsResetPending: false,
        );
        await _repo.setFlags(next);
        _flags = next;
      }
    } catch (e) {
      debugPrint('Analytics id sync failed: $e');
    }
  }

  Future<void> open() => _run(() async {
    try {
      await _sweepClips(orphans: !_loaded);
      await _load();
      if (!_analyticsStarted) {
        _analyticsStarted = true;
        try {
          await _analytics.start(enabled: _flags.shareUsage);
          if (_flags.shareUsage) {
            await _syncUsageId();
          }
        } catch (e) {
          debugPrint('Analytics start failed: $e');
        }
      }
      var recorded = false;
      final learnedMisses = <int>[];
      for (final e in _homes.entries.toList()) {
        final miss = e.value.firstMissToRecord;
        if (miss != null) {
          await _repo.recordFirstMiss(e.key, miss);
          learnedMisses.add(miss);
          recorded = true;
        }
      }
      if (recorded) await _load();
      try {
        _widgetKinds = (await _widgets.installedKinds()).toList()..sort();
      } catch (e) {
        debugPrint('Widget kinds lookup failed: $e');
        _widgetKinds = const [];
      }
      _loaded = true;
      _loadError = null;
      await _reschedule();
      await _pushWidget();
      _updateSuperProps();
      for (final miss in learnedMisses) {
        _track(quitDayLearned(miss));
      }
      final day = _today;
      for (final e in _homes.entries) {
        final h = e.value;
        if (h.rescue != RescueReason.none &&
            _flags.shareUsage &&
            _shownRescues.add((e.key, day))) {
          _track(
            rescueShown(h.rescue, day: h.dayNumber, attempt: h.attemptNumber),
          );
        }
      }
    } catch (e) {
      _loadError = e;
      rethrow;
    } finally {
      notifyListeners();
    }
  });

  /// Shows another habit. Ignored for an unknown or archived id.
  Future<void> selectHabit(int id) => _run(() async {
    if (!_snapshots.containsKey(id)) return;
    _viewing = canCheckIn(id) ? null : id;
    await _repo.setFlags((await _repo.flags()).copyWith(selectedHabitId: id));
    await _refresh();
  });

  /// Archives or restores a habit. Archiving stops its reminders (only
  /// usable habits get them) and moves the selection to the next live habit.
  /// The last live habit can't be archived. Anyone can restore; without Pro
  /// the restored habit is read-only and the usable one stays usable.
  Future<void> setArchived(int habitId, bool archived) => _run(() async {
    final h = _habits.where((x) => x.id == habitId).firstOrNull;
    if (h == null || h.archived == archived) return;
    if (archived) {
      final live = [
        for (final x in _habits)
          if (!x.archived) x.id,
      ];
      if (live.length < 2) return;
      if (!canArchive(habitId)) return;
      // Archiving the usable habit hands usability to another one: that is
      // the free user's one switch.
      if (!entitlement.isPro && usableHabitIds.contains(habitId)) {
        await _repo.setFlags(
          (await _repo.flags()).copyWith(freeSwitchUsed: true),
        );
      }
      await _repo.updateHabit(h.copyWith(archived: true));
      if (_selected == habitId) {
        // The next live habit after it, wrapping; a usable one if any.
        final i = live.indexOf(habitId);
        final order = [...live.skip(i + 1), ...live.take(i)];
        final usable = usableHabitIds;
        final next = order.where(usable.contains).firstOrNull ?? order.first;
        await _repo.setFlags(
          (await _repo.flags()).copyWith(selectedHabitId: next),
        );
      }
    } else {
      // Without Pro the restored habit comes back read-only. Pin the habit
      // that is usable now first: otherwise the "oldest" default could make
      // an older restored habit the usable one behind the user's back.
      if (!entitlement.isPro) {
        final current = usableHabitIds.firstOrNull;
        if (current != null && current != _flags.freeHabitId) {
          await _repo.setFlags(
            (await _repo.flags()).copyWith(freeHabitId: current),
          );
        }
      }
      await _repo.updateHabit(h.copyWith(archived: false));
    }
    await _refresh();
  });

  /// Stores what a successful Play query found. Never call it after a failed
  /// query: the stored result (and its 7-day grace) must stay.
  Future<void> recordOwned(OwnedPurchases owned) => _run(() async {
    final e = fromOwned(owned, _clock());
    final f = await _repo.flags();
    await _repo.setFlags(
      f.copyWith(
        proSource: e.source,
        proCheckedAt: e.checkedAt,
        // Pro again: the one free switch is back for the next time it ends.
        freeSwitchUsed: e.isPro ? false : null,
      ),
    );
    await _refresh();
  });

  /// The free user's one change of usable habit: ignored for an unknown or
  /// archived id, with Pro, for the habit that is already usable, and once
  /// the switch is spent. Pro again gives it back.
  Future<void> setFreeHabit(int id) => _run(() async {
    if (!_habits.any((h) => h.id == id && !h.archived)) return;
    if (!canSwitchFreeHabit || usableHabitIds.contains(id)) return;
    await _repo.setFlags(
      (await _repo.flags()).copyWith(freeHabitId: id, freeSwitchUsed: true),
    );
    await _refresh();
  });

  Future<void> createHabit({
    required String name,
    String? tiny,
    required String why,
    required int reminderMinutes,
    String emoji = defaultEmoji,
    String? templateId,
    QuitDayAnswer? quizQuitDay,
    QuitReason? quizReason,
    bool shortFlow = false,
  }) => _run(() async {
    final now = _clock();
    final t = tiny?.trim();
    await _repo.createHabit(
      Habit(
        id: 0,
        name: name.trim(),
        tiny: (t == null || t.isEmpty) ? null : t,
        why: why.trim(),
        reminderMinutes: reminderMinutes,
        createdAt: now,
        emoji: emoji,
        templateId: templateId,
        quizQuitDay: quizQuitDay,
        quizReason: quizReason,
      ),
      dayKeyOf(now),
    );
    await _refresh();
    _track(
      habitCreated(
        templateId: templateId,
        quizQuitDay: quizQuitDay,
        quizReason: quizReason,
        reminderMinutes: reminderMinutes,
        shortFlow: shortFlow,
      ),
    );
  });

  /// Fresh start on one habit while others exist: a new habit (set up by
  /// the user) takes [oldId]'s place in the list and is selected. No Pro
  /// gate: it replaces, it does not add. Kept clips move to the new habit.
  /// If [oldId] was the free user's usable habit, the new one is.
  Future<void> replaceHabit(
    int oldId, {
    required bool keepClips,
    required String name,
    String? tiny,
    required String why,
    required int reminderMinutes,
    String emoji = defaultEmoji,
    String? templateId,
    QuitDayAnswer? quizQuitDay,
    QuitReason? quizReason,
    bool shortFlow = false,
  }) => _run(() async {
    final wasFreeUsable = !entitlement.isPro && usableHabitIds.contains(oldId);
    final now = _clock();
    final t = tiny?.trim();
    final r = await _repo.replaceHabit(
      oldId,
      Habit(
        id: 0,
        name: name.trim(),
        tiny: (t == null || t.isEmpty) ? null : t,
        why: why.trim(),
        reminderMinutes: reminderMinutes,
        createdAt: now,
        emoji: emoji,
        templateId: templateId,
        quizQuitDay: quizQuitDay,
        quizReason: quizReason,
      ),
      dayKeyOf(now),
      keepClips: keepClips,
    );
    final id = r.id;
    if (id != null && wasFreeUsable) {
      await _repo.setFlags((await _repo.flags()).copyWith(freeHabitId: id));
    }
    final files = _clipFiles;
    await _deleteFiles(
      files == null ? r.deletedPaths : r.deletedPaths.map(files.resolve),
    );
    // The user just set it up: show it, even if it is read-only.
    _viewing = id;
    await _refresh();
    if (id != null && canCheckIn(id)) _viewing = null;
    if (id != null) {
      _track(
        habitCreated(
          templateId: templateId,
          quizQuitDay: quizQuitDay,
          quizReason: quizReason,
          reminderMinutes: reminderMinutes,
          shortFlow: shortFlow,
        ),
      );
    }
  });

  /// Edits the habit after setup. Changing the reminder time re-plans the
  /// reminders, because every op ends in [_refresh].
  Future<void> updateHabit({
    required String name,
    String? tiny,
    required String why,
    required int reminderMinutes,
  }) => _run(() async {
    final s = snapshot;
    if (s == null || _selectedReadOnly) return;
    final reminderChanged = s.habit.reminderMinutes != reminderMinutes;
    final t = tiny?.trim();
    await _repo.updateHabit(
      s.habit.copyWith(
        name: name.trim(),
        tiny: (t == null || t.isEmpty) ? null : t,
        why: why.trim(),
        reminderMinutes: reminderMinutes,
      ),
    );
    await _refresh();
    if (reminderChanged) {
      _track(settingChanged(SettingName.reminderTime, reminderMinutes ~/ 60));
    }
  });

  Future<bool> requestNotificationPermission() async {
    final granted = await _reminders.requestPermission();
    _track(notificationPermission(granted: granted));
    return granted;
  }

  Future<void> checkIn() => _run(() async {
    final s = snapshot;
    final h = home;
    if (s == null || h == null || !canCheckIn(s.habit.id)) return;
    final ok = await _repo.checkIn(
      s.habit.id,
      _today,
      tiny: h.rescue != RescueReason.none,
    );
    await _refresh();
    if (!ok) return;
    _track(checkedIn(day: h.dayNumber, attempt: h.attemptNumber));
    if (h.rescue != RescueReason.none) {
      _track(rescueAction(RescueActionKind.checkIn, day: h.dayNumber));
    }
  });

  Future<void> pickBackUp() => _run(() async {
    final s = snapshot;
    final h = home;
    if (s == null || h == null || _selectedReadOnly) return;
    await _repo.pickBackUp(s.habit.id, _today);
    await _refresh();
    _track(rescueAction(RescueActionKind.pickBackUp, day: h.dayNumber));
  });

  Future<void> resetAttempt() => _run(() async {
    final s = snapshot;
    final h = home;
    if (s == null || h == null || _selectedReadOnly) return;
    await _repo.resetAttempt(s.habit.id, _today);
    await _refresh();
    _track(rescueAction(RescueActionKind.reset, day: h.dayNumber));
  });

  Future<void> freshStart({required bool keepClips}) => _run(() async {
    final s = snapshot;
    final h = home;
    if (s == null || h == null) return;
    final paths = await _repo.freshStart(s.habit.id, keepClips: keepClips);
    final files = _clipFiles;
    await _deleteFiles(files == null ? paths : paths.map(files.resolve));
    await _refresh();
    _track(events.freshStart(keepClips: keepClips, dayReached: h.dayNumber));
  });

  Future<void> _deleteFiles(Iterable<String> paths) async {
    final files = _clipFiles;
    if (files == null) return;
    for (final p in paths) {
      try {
        await files.delete(p);
      } catch (e) {
        debugPrint('Clip file delete failed: $e');
      }
    }
  }

  Future<void> addClip(ClipType type, String path, int durationMs) =>
      _run(() async {
        final s = snapshot;
        final h = home;
        if (s == null || h == null) {
          throw StateError('No habit to attach the clip to');
        }
        // Throws rather than ignoring it, so the record screen says it
        // could not save and deletes the file.
        if (_selectedReadOnly) {
          throw StateError('This habit is read-only');
        }
        await _repo.addClip(
          s.habit.id,
          type,
          _clipFiles?.relative(path) ?? path,
          h.dayNumber,
          durationMs,
          _clock(),
          attempt: h.attemptNumber,
        );
        await _refresh();
        _track(clipRecorded(type, durationMs: durationMs));
      });

  Future<void> deleteClip(int id) => _run(() async {
    final clip = snapshot?.clips.where((c) => c.id == id).firstOrNull;
    await _repo.deleteClip(id);
    if (clip != null) await _deleteFiles([clip.path]);
    await _refresh();
  });

  Future<void> markWallSeen() => _run(() async {
    final s = snapshot;
    final h = home;
    if (s == null || h == null) return;
    await _repo.markWallCelebrated(s.habit.id, s.current.number);
    await _refresh();
    _track(wallPassed(h.quitTarget));
  });

  /// The day-14 share card was shown for the selected habit; never again.
  Future<void> markDayFourteenSeen() => _run(() async {
    final s = snapshot;
    final h = home;
    if (s == null || h == null) return;
    await _repo.updateHabit(s.habit.copyWith(dayFourteenShown: true));
    await _refresh();
    _track(dayFourteenReached(h.attemptNumber));
  });

  Future<void> markWeeklyReplaySeen() => _run(() async {
    final s = snapshot;
    if (s == null) return;
    await _repo.updateHabit(
      s.habit.copyWith(lastWeeklyReplayDayNumber: home?.dayNumber),
    );
    await _refresh();
  });

  bool get shareUsage => _flags.shareUsage;
  String? get usageId => _flags.analyticsId;

  Future<void> setHomeStyle(HomeStyle s) => _setFlags(
    (f, _) => f.copyWith(homeStyle: s),
    event: (f) =>
        f.homeStyle != s ? settingChanged(SettingName.homeStyle, s) : null,
  );

  Future<void> setCheckInMode(CheckInMode m) => _setFlags(
    (f, _) => f.copyWith(checkInMode: m),
    event: (f) =>
        f.checkInMode != m ? settingChanged(SettingName.checkInMode, m) : null,
  );

  Future<void> setShareUsage(bool on) => _run(() async {
    final next = (await _repo.flags()).copyWith(shareUsage: on);
    await _repo.setFlags(next);
    _flags = next;
    var enabledOk = false;
    try {
      await _analytics.setEnabled(on);
      enabledOk = true;
    } catch (e) {
      debugPrint('Analytics setEnabled failed: $e');
    }
    if (on && enabledOk) {
      await _syncUsageId();
    }
    await _refresh();
    if (on) {
      _track(settingChanged(SettingName.shareUsage, true));
    }
  });

  /// Records a usage-data deletion request after the email app opens.
  /// Clears the stored ID and marks a reset pending, then resets immediately
  /// if sharing is on (or defers until sharing is next enabled). Never throws.
  Future<void> usageDeletionRequested() => _run(() async {
    try {
      await _repo.setFlags(
        (await _repo.flags()).copyWith(
          analyticsId: null,
          analyticsResetPending: true,
        ),
      );
      _flags = await _repo.flags();
      if (_flags.shareUsage) {
        await _syncUsageId();
      }
      await _refresh();
    } catch (e) {
      debugPrint('Analytics deletion request failed: $e');
    }
  });

  Future<void> markTipsSeen() =>
      _setFlags((f, _) => f.copyWith(tipsSeen: true));

  Future<void> _setFlags(
    Flags Function(Flags, HomeState?) change, {
    AnalyticsEvent? Function(Flags before)? event,
  }) => _run(() async {
    final s = snapshot;
    if (s == null) return;
    final e = event?.call(s.flags);
    await _repo.setFlags(change(s.flags, home));
    await _refresh();
    if (e != null) _track(e);
  });
}
