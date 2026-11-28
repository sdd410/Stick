import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../data/repository.dart';
import '../config.dart';
import '../domain/day_clock.dart';
import '../domain/entitlement.dart';
import '../domain/habit_access.dart' as access;
import '../domain/habit_engine.dart';
import '../domain/models.dart';
import '../domain/onboarding.dart';
import '../services/clip_files.dart';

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
    bool allPro = allProBuild,
  }) : _repo = repo,
       _clock = clock,
       _reminders = reminders,
       _clipFiles = clipFiles,
       _allPro = allPro;

  final StickRepository _repo;
  final Clock _clock;
  final ReminderSink _reminders;
  final ClipFiles? _clipFiles;
  final bool _allPro;
  Flags _flags = const Flags(homeStyle: HomeStyle.bigNumber);

  List<Habit> _habits = const [];
  final Map<int, Snapshot> _snapshots = {};
  final Map<int, HomeState> _homes = {};
  int? _selected;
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

  bool canCheckIn(int habitId) => usableHabitIds.contains(habitId);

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
    final homes = <int, HomeState>{};
    final files = _clipFiles;
    for (final h in habits) {
      if (h.archived) continue;
      var s = await _repo.load(h.id);
      if (s == null) continue;
      if (files != null) {
        // Rows hold paths relative to the clip root; the app works with
        // absolute ones.
        s = s.withClips([
          for (final c in s.clips) c.copyWith(path: files.resolve(c.path)),
        ]);
      }
      snapshots[h.id] = s;
      homes[h.id] = _compute(s);
    }
    // A stale or archived selection falls back to the first live habit, so a
    // user with habits never lands on setup.
    final wanted = flags.selectedHabitId;
    _habits = habits;
    _flags = flags;
    _snapshots
      ..clear()
      ..addAll(snapshots);
    _homes
      ..clear()
      ..addAll(homes);
    _selected = snapshots.containsKey(wanted)
        ? wanted
        : snapshots.keys.firstOrNull;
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

  Future<void> _refresh() async {
    try {
      await _load();
      _loaded = true;
      await _reschedule();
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

  Future<void> open() => _run(() async {
    try {
      await _sweepClips(orphans: !_loaded);
      await _load();
      var recorded = false;
      for (final e in _homes.entries.toList()) {
        final miss = e.value.firstMissToRecord;
        if (miss != null) {
          await _repo.recordFirstMiss(e.key, miss);
          recorded = true;
        }
      }
      if (recorded) await _load();
      _loaded = true;
      _loadError = null;
      await _reschedule();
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
    await _repo.setFlags((await _repo.flags()).copyWith(selectedHabitId: id));
    await _refresh();
  });

  /// Stores what a successful Play query found. Never call it after a failed
  /// query: the stored result (and its 7-day grace) must stay.
  Future<void> recordOwned(OwnedPurchases owned) => _run(() async {
    final e = fromOwned(owned, _clock());
    await _repo.setFlags(
      (await _repo.flags()).copyWith(
        proSource: e.source,
        proCheckedAt: e.checkedAt,
      ),
    );
    await _refresh();
  });

  /// Chooses which habit stays usable without Pro. Ignored for an unknown or
  /// archived id.
  Future<void> setFreeHabit(int id) => _run(() async {
    if (!_habits.any((h) => h.id == id && !h.archived)) return;
    await _repo.setFlags((await _repo.flags()).copyWith(freeHabitId: id));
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
    if (s == null) return;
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
  });

  Future<bool> requestNotificationPermission() =>
      _reminders.requestPermission();

  Future<void> checkIn() => _run(() async {
    final s = snapshot;
    final h = home;
    if (s == null || h == null || !canCheckIn(s.habit.id)) return;
    await _repo.checkIn(
      s.habit.id,
      _today,
      tiny: h.rescue != RescueReason.none,
    );
    await _refresh();
  });

  Future<void> pickBackUp() => _run(() async {
    final s = snapshot;
    if (s == null) return;
    await _repo.pickBackUp(s.habit.id, _today);
    await _refresh();
  });

  Future<void> resetAttempt() => _run(() async {
    final s = snapshot;
    if (s == null) return;
    await _repo.resetAttempt(s.habit.id, _today);
    await _refresh();
  });

  Future<void> freshStart({required bool keepClips}) => _run(() async {
    final s = snapshot;
    if (s == null) return;
    final paths = await _repo.freshStart(s.habit.id, keepClips: keepClips);
    final files = _clipFiles;
    await _deleteFiles(files == null ? paths : paths.map(files.resolve));
    await _refresh();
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
      });

  Future<void> deleteClip(int id) => _run(() async {
    final clip = snapshot?.clips.where((c) => c.id == id).firstOrNull;
    await _repo.deleteClip(id);
    if (clip != null) await _deleteFiles([clip.path]);
    await _refresh();
  });

  Future<void> markWallSeen() => _run(() async {
    final s = snapshot;
    if (s == null) return;
    await _repo.markWallCelebrated(s.habit.id, s.current.number);
    await _refresh();
  });

  Future<void> markWeeklyReplaySeen() => _run(() async {
    final s = snapshot;
    if (s == null) return;
    await _repo.updateHabit(
      s.habit.copyWith(lastWeeklyReplayDayNumber: home?.dayNumber),
    );
    await _refresh();
  });

  Future<void> setHomeStyle(HomeStyle s) =>
      _setFlags((f, _) => f.copyWith(homeStyle: s));

  Future<void> setCheckInMode(CheckInMode m) =>
      _setFlags((f, _) => f.copyWith(checkInMode: m));

  Future<void> markTipsSeen() =>
      _setFlags((f, _) => f.copyWith(tipsSeen: true));

  Future<void> _setFlags(Flags Function(Flags, HomeState?) change) =>
      _run(() async {
        final s = snapshot;
        if (s == null) return;
        await _repo.setFlags(change(s.flags, home));
        await _refresh();
      });
}
