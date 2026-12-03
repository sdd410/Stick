import 'package:drift/drift.dart';

import '../domain/day_clock.dart';
import '../domain/habit_engine.dart';
import '../domain/onboarding.dart' show firstQuitTarget;
import '../domain/models.dart';
import 'database.dart' as db;

class Snapshot {
  const Snapshot({
    required this.habit,
    required this.current,
    required this.ended,
    required this.allCheckIns,
    required this.clips,
    required this.flags,
  });

  final Habit habit;
  final Attempt current;
  final List<Attempt> ended;

  /// Check-ins of every attempt (Progress totals).
  final List<CheckIn> allCheckIns;
  final List<Clip> clips;
  final Flags flags;

  /// Only the current attempt's check-ins: what the engine should be given.
  List<CheckIn> get currentCheckIns =>
      allCheckIns.where((c) => c.attempt == current.number).toList();

  Snapshot withClips(List<Clip> clips) => Snapshot(
    habit: habit,
    current: current,
    ended: ended,
    allCheckIns: allCheckIns,
    clips: clips,
    flags: flags,
  );

  @override
  bool operator ==(Object other) =>
      other is Snapshot &&
      other.habit == habit &&
      other.current == current &&
      _listEq(other.ended, ended) &&
      _listEq(other.allCheckIns, allCheckIns) &&
      _listEq(other.clips, clips) &&
      other.flags == flags;

  @override
  int get hashCode => Object.hash(
    habit,
    current,
    Object.hashAll(ended),
    Object.hashAll(allCheckIns),
    Object.hashAll(clips),
    flags,
  );
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

class StickRepository {
  StickRepository(this._db);

  final db.StickDatabase _db;

  Habit _habit(db.Habit r) => Habit(
    id: r.id,
    name: r.name,
    tiny: r.tiny,
    why: r.why,
    reminderMinutes: r.reminderMinutes,
    createdAt: r.createdAt,
    emoji: r.emoji,
    templateId: r.templateId,
    quizQuitDay: r.quizQuitDay,
    quizReason: r.quizReason,
    archived: r.archived,
    position: r.position,
    lastWeeklyReplayDayNumber: r.lastWeeklyReplayDayNumber,
    dayFourteenShown: r.dayFourteenShown,
  );

  Attempt _attempt(db.Attempt r) => Attempt(
    number: r.number,
    startDay: r.startDay,
    quitTarget: r.quitTarget,
    firstMissDay: r.firstMissDay,
    resumedDay: r.resumedDay,
    finalDay: r.finalDay,
    endedDay: r.endedDay,
    wallCelebrated: r.wallCelebrated,
  );

  Clip _clip(db.Clip r) => Clip(
    id: r.id,
    type: r.type,
    path: r.path,
    recordedAt: r.recordedAt,
    dayNumber: r.dayNumber,
    durationMs: r.durationMs,
    attempt: r.attempt,
  );

  Flags _flags(db.Flag r) => Flags(
    homeStyle: r.homeStyle,
    checkInMode: r.checkInMode,
    tipsSeen: r.tipsSeen,
    selectedHabitId: r.selectedHabitId,
    freeHabitId: r.freeHabitId,
    freeSwitchUsed: r.freeSwitchUsed,
    proSource: r.proSource,
    proCheckedAt: r.proCheckedAt,
    shareUsage: r.shareUsage,
    analyticsId: r.analyticsId,
    analyticsResetPending: r.analyticsResetPending,
  );

  /// Every clip row of every habit, kept ones (habit 0) included, even when
  /// no habit exists. Paths are as stored.
  Future<List<Clip>> allClips() async {
    final rows = await (_db.select(
      _db.clips,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    return rows.map(_clip).toList();
  }

  /// Every habit, archived ones included, by position then id.
  Future<List<Habit>> habits() async {
    final rows =
        await (_db.select(_db.habits)..orderBy([
              (t) => OrderingTerm.asc(t.position),
              (t) => OrderingTerm.asc(t.id),
            ]))
            .get();
    return rows.map(_habit).toList();
  }

  /// The global flags row, or [defaultFlags] when there is none.
  Future<Flags> flags() async {
    final row = await _db.select(_db.flags).getSingleOrNull();
    return row == null ? defaultFlags : _flags(row);
  }

  Future<Snapshot?> load(int habitId) async {
    final habitRow = await (_db.select(
      _db.habits,
    )..where((t) => t.id.equals(habitId))).getSingleOrNull();
    if (habitRow == null) return null;
    final attempts =
        await (_db.select(_db.attempts)
              ..where((t) => t.habitId.equals(habitId))
              ..orderBy([(t) => OrderingTerm.asc(t.number)]))
            .get();
    if (attempts.isEmpty) return null;
    final checkIns =
        await (_db.select(_db.checkIns)
              ..where((t) => t.habitId.equals(habitId))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    final clipRows =
        await (_db.select(_db.clips)
              ..where((t) => t.habitId.equals(habitId))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();

    final all = attempts.map(_attempt).toList();
    final current = all.firstWhere(
      (a) => a.endedDay == null,
      orElse: () => all.last,
    );
    return Snapshot(
      habit: _habit(habitRow),
      current: current,
      ended: all.where((a) => a.number != current.number).toList(),
      allCheckIns: [
        for (final c in checkIns)
          CheckIn(day: c.day, attempt: c.attempt, tiny: c.tiny),
      ],
      clips: clipRows.map(_clip).toList(),
      flags: await flags(),
    );
  }

  /// Every field but the id, which never changes.
  db.HabitsCompanion _habitCompanion(Habit h) => db.HabitsCompanion(
    name: Value(h.name),
    tiny: Value(h.tiny),
    why: Value(h.why),
    reminderMinutes: Value(h.reminderMinutes),
    createdAt: Value(h.createdAt),
    emoji: Value(h.emoji),
    templateId: Value(h.templateId),
    quizQuitDay: Value(h.quizQuitDay),
    quizReason: Value(h.quizReason),
    archived: Value(h.archived),
    position: Value(h.position),
    lastWeeklyReplayDayNumber: Value(h.lastWeeklyReplayDayNumber),
    dayFourteenShown: Value(h.dayFourteenShown),
  );

  Future<int?> _aggregate(Expression<int> e, TableInfo t) =>
      (_db.selectOnly(t)..addColumns([e])).map((r) => r.read(e)).getSingle();

  /// Adds [h] (its id and position are ignored) with attempt 1, adopts the
  /// clips kept across a fresh start and selects it. Returns the new id.
  Future<int> createHabit(Habit h, DayKey today) => _db.transaction(() async {
    final maxPos = await _aggregate(_db.habits.position.max(), _db.habits);
    return _insertHabit(h, today, maxPos == null ? 0 : maxPos + 1);
  });

  /// Inserts [h] at [position] with attempt 1, adopts habit-0 clips and
  /// selects it. Call inside a transaction.
  Future<int> _insertHabit(Habit h, DayKey today, int position) async {
    final id = (await _aggregate(_db.habits.id.max(), _db.habits) ?? 0) + 1;
    await _db
        .into(_db.habits)
        .insert(
          _habitCompanion(h.copyWith(position: position))
              .copyWith(id: Value(id)),
        );
    await _db
        .into(_db.attempts)
        .insert(
          db.AttemptsCompanion.insert(
            habitId: id,
            number: 1,
            startDay: today,
            quitTarget: firstQuitTarget(h.quizQuitDay),
          ),
        );
    await (_db.update(_db.clips)..where((t) => t.habitId.equals(0))).write(
      db.ClipsCompanion(habitId: Value(id)),
    );
    await _db
        .into(_db.flags)
        .insert(
          db.FlagsCompanion(id: const Value(1), selectedHabitId: Value(id)),
          onConflict: DoUpdate(
            (_) => db.FlagsCompanion(selectedHabitId: Value(id)),
          ),
        );
    return id;
  }

  /// Fresh start on one of several habits: [h] (id and position ignored)
  /// takes habit [oldId]'s place in the list and is selected, and [oldId] is
  /// deleted with its attempts and check-ins. Its clips move to the new
  /// habit if [keepClips] (as kept clips, attempt 0), else they are deleted
  /// and their paths returned. If [oldId] was the free habit, the new one
  /// is. Returns a null id (and changes nothing) when [oldId] is unknown.
  Future<({int? id, List<String> deletedPaths})> replaceHabit(
    int oldId,
    Habit h,
    DayKey today, {
    required bool keepClips,
  }) => _db.transaction(() async {
    final old = await (_db.select(
      _db.habits,
    )..where((t) => t.id.equals(oldId))).getSingleOrNull();
    if (old == null) return (id: null, deletedPaths: const <String>[]);
    final paths = await _dropHabit(oldId, keepClips: keepClips);
    final id = await _insertHabit(h, today, old.position);
    final f = await flags();
    if (f.freeHabitId == oldId) {
      await (_db.update(_db.flags)..where((t) => t.id.equals(1))).write(
        db.FlagsCompanion(freeHabitId: Value(id)),
      );
    }
    return (id: id, deletedPaths: paths);
  });
  Future<void> updateHabit(Habit h) async {
    await (_db.update(
      _db.habits,
    )..where((t) => t.id.equals(h.id))).write(_habitCompanion(h));
  }

  Future<Attempt?> _currentAttempt(int habitId) async {
    final rows =
        await (_db.select(_db.attempts)
              ..where((t) => t.habitId.equals(habitId) & t.endedDay.isNull())
              ..orderBy([(t) => OrderingTerm.desc(t.number)])
              ..limit(1))
            .get();
    return rows.isEmpty ? null : _attempt(rows.first);
  }

  /// Updates [habitId]'s attempt [number].
  UpdateStatement<db.$AttemptsTable, db.Attempt> _attemptRow(
    int habitId,
    int number,
  ) =>
      _db.update(_db.attempts)
        ..where((t) => t.habitId.equals(habitId) & t.number.equals(number));

  Future<bool> checkIn(int habitId, DayKey today, {required bool tiny}) async {
    final cur = await _currentAttempt(habitId);
    if (cur == null) return false;
    return _db.transaction(() async {
      final before = await _db.checkIns.count().getSingle();
      await _db
          .into(_db.checkIns)
          .insert(
            db.CheckInsCompanion.insert(
              habitId: habitId,
              day: today,
              attempt: cur.number,
              tiny: tiny,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      // insertOrIgnore returns a stale rowid when ignored, so compare counts.
      final after = await _db.checkIns.count().getSingle();
      return after > before;
    });
  }

  Future<void> pickBackUp(int habitId, DayKey today) async {
    final cur = await _currentAttempt(habitId);
    if (cur == null) return;
    await _attemptRow(
      habitId,
      cur.number,
    ).write(db.AttemptsCompanion(resumedDay: Value(today)));
  }

  /// Writes only while the current attempt has no first miss yet.
  Future<void> recordFirstMiss(int habitId, int dayNumber) async {
    final cur = await _currentAttempt(habitId);
    if (cur == null || cur.firstMissDay != null) return;
    await _attemptRow(
      habitId,
      cur.number,
    ).write(db.AttemptsCompanion(firstMissDay: Value(dayNumber)));
  }

  Future<void> resetAttempt(
    int habitId,
    DayKey today,
  ) => _db.transaction(() async {
    final cur = await _currentAttempt(habitId);
    if (cur == null) return;
    final mine =
        await (_db.select(_db.checkIns)..where(
              (t) => t.habitId.equals(habitId) & t.attempt.equals(cur.number),
            ))
            .get();
    final finalDay = finalDayOf([
      for (final c in mine)
        CheckIn(day: c.day, attempt: c.attempt, tiny: c.tiny),
    ]);
    await _attemptRow(habitId, cur.number).write(
      db.AttemptsCompanion(finalDay: Value(finalDay), endedDay: Value(today)),
    );
    final endedRows = await (_db.select(
      _db.attempts,
    )..where((t) => t.habitId.equals(habitId) & t.endedDay.isNotNull())).get();
    final target = quitTargetFor(endedRows.map(_attempt).toList());
    await _db
        .into(_db.attempts)
        .insert(
          db.AttemptsCompanion.insert(
            habitId: habitId,
            number: cur.number + 1,
            startDay: today,
            quitTarget: target,
          ),
        );
    // The weekly replay is per attempt: day 7 of the new attempt is due
    // again.
    await (_db.update(_db.habits)..where((t) => t.id.equals(habitId))).write(
      const db.HabitsCompanion(lastWeeklyReplayDayNumber: Value(null)),
    );
  });

  /// Deletes habit [habitId] with its attempts and check-ins. Its clip rows
  /// are deleted too, unless [keepClips]: then they move to habit 0 (owned
  /// by none) for the next [createHabit] to adopt. If it was selected, the
  /// lowest remaining id is selected (or none). The global flags stay.
  /// Returns the deleted clips' file paths so the caller can remove the
  /// files.
  Future<List<String>> freshStart(int habitId, {required bool keepClips}) =>
      _db.transaction(() async {
        final paths = await _dropHabit(habitId, keepClips: keepClips);
        final f = await flags();
        if (f.selectedHabitId == habitId) {
          final next = await _aggregate(_db.habits.id.min(), _db.habits);
          await (_db.update(_db.flags)..where((t) => t.id.equals(1))).write(
            db.FlagsCompanion(selectedHabitId: Value(next)),
          );
        }
        return paths;
      });

  /// Deletes [habitId] with its attempts and check-ins; its clips move to
  /// habit 0 if [keepClips], else are deleted (their paths are returned).
  /// Call inside a transaction.
  Future<List<String>> _dropHabit(
    int habitId, {
    required bool keepClips,
  }) async {
    final mine = _db.clips.habitId.equals(habitId);
    var paths = <String>[];
    if (keepClips) {
      await (_db.update(_db.clips)..where((_) => mine)).write(
        const db.ClipsCompanion(habitId: Value(0), attempt: Value(0)),
      );
    } else {
      final rows = await (_db.select(_db.clips)..where((_) => mine)).get();
      paths = rows.map((r) => r.path).toList();
      await (_db.delete(_db.clips)..where((_) => mine)).go();
    }
    await (_db.delete(
      _db.checkIns,
    )..where((t) => t.habitId.equals(habitId))).go();
    await (_db.delete(
      _db.attempts,
    )..where((t) => t.habitId.equals(habitId))).go();
    await (_db.delete(_db.habits)..where((t) => t.id.equals(habitId))).go();
    return paths;
  }

  Future<Clip> addClip(
    int habitId,
    ClipType t,
    String path,
    int dayNumber,
    int durationMs,
    DateTime at, {
    required int attempt,
  }) async {
    final id = await _db
        .into(_db.clips)
        .insert(
          db.ClipsCompanion.insert(
            habitId: habitId,
            type: t,
            path: path,
            recordedAt: at,
            dayNumber: dayNumber,
            durationMs: durationMs,
            attempt: attempt,
          ),
        );
    return Clip(
      id: id,
      type: t,
      path: path,
      recordedAt: at,
      dayNumber: dayNumber,
      durationMs: durationMs,
      attempt: attempt,
    );
  }

  Future<void> deleteClip(int id) async {
    await (_db.delete(_db.clips)..where((t) => t.id.equals(id))).go();
  }

  /// The "past your wall" moment was shown for this attempt.
  Future<void> markWallCelebrated(int habitId, int attemptNumber) async {
    await _attemptRow(
      habitId,
      attemptNumber,
    ).write(const db.AttemptsCompanion(wallCelebrated: Value(true)));
  }

  db.FlagsCompanion _flagsCompanion(Flags f) => db.FlagsCompanion(
    id: const Value(1),
    homeStyle: Value(f.homeStyle),
    checkInMode: Value(f.checkInMode),
    tipsSeen: Value(f.tipsSeen),
    selectedHabitId: Value(f.selectedHabitId),
    freeHabitId: Value(f.freeHabitId),
    freeSwitchUsed: Value(f.freeSwitchUsed),
    proSource: Value(f.proSource),
    proCheckedAt: Value(f.proCheckedAt),
    shareUsage: Value(f.shareUsage),
    analyticsId: Value(f.analyticsId),
    analyticsResetPending: Value(f.analyticsResetPending),
  );

  Future<void> setFlags(Flags f) async {
    await _db.into(_db.flags).insertOnConflictUpdate(_flagsCompanion(f));
  }
}
