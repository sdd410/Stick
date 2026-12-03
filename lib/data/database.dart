import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/entitlement.dart' show ProSource;
import '../domain/models.dart' show CheckInMode, ClipType, HomeStyle;
import '../domain/onboarding.dart' show QuitDayAnswer, QuitReason, defaultEmoji;

part 'database.g.dart';

/// One row per habit. The repository assigns ids (max + 1, from 1).
class Habits extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get tiny => text().nullable()();
  TextColumn get why => text()();
  IntColumn get reminderMinutes => integer()();
  DateTimeColumn get createdAt => dateTime()();

  // Onboarding (1.1). Added to schema 1: no build with an older schema 1
  // was ever shipped to anyone but the developer (reinstall to upgrade).
  TextColumn get emoji => text().withDefault(const Constant(defaultEmoji))();
  TextColumn get templateId => text().nullable()();
  TextColumn get quizQuitDay => textEnum<QuitDayAnswer>().nullable()();
  TextColumn get quizReason => textEnum<QuitReason>().nullable()();

  // Schema 2 (1.2).
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  IntColumn get lastWeeklyReplayDayNumber => integer().nullable()();
  BoolColumn get dayFourteenShown =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Attempts extends Table {
  IntColumn get habitId => integer()();
  IntColumn get number => integer()();
  TextColumn get startDay => text()();
  IntColumn get quitTarget => integer()();
  IntColumn get firstMissDay => integer().nullable()();
  TextColumn get resumedDay => text().nullable()();
  IntColumn get finalDay => integer().nullable()();
  TextColumn get endedDay => text().nullable()();
  BoolColumn get wallCelebrated =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {habitId, number};
}

class CheckIns extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId => integer()();
  TextColumn get day => text()();
  IntColumn get attempt => integer()();
  BoolColumn get tiny => boolean()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {habitId, attempt, day},
  ];
}

class Clips extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The habit it belongs to (0 = kept across a fresh start, owned by none).
  IntColumn get habitId => integer()();
  // Stored by name, so reordering the enum can never relabel old rows.
  TextColumn get type => textEnum<ClipType>()();

  /// Relative to the clip root (`clips/<millis>.m4a`), so a moved app
  /// directory does not break rows.
  TextColumn get path => text()();

  /// The attempt this clip was recorded in (0 = kept across a fresh start).
  IntColumn get attempt => integer()();
  DateTimeColumn get recordedAt => dateTime()();
  IntColumn get dayNumber => integer()();
  IntColumn get durationMs => integer()();
}

/// Single row (id is always 1): settings shared by every habit.
class Flags extends Table {
  IntColumn get id => integer()();
  TextColumn get homeStyle =>
      textEnum<HomeStyle>().withDefault(const Constant('bigNumber'))();
  TextColumn get checkInMode =>
      textEnum<CheckInMode>().withDefault(const Constant('slide'))();
  BoolColumn get tipsSeen => boolean().withDefault(const Constant(false))();
  IntColumn get selectedHabitId => integer().nullable()();
  IntColumn get freeHabitId => integer().nullable()();
  BoolColumn get freeSwitchUsed =>
      boolean().withDefault(const Constant(false))();
  TextColumn get proSource => textEnum<ProSource>().nullable()();
  DateTimeColumn get proCheckedAt => dateTime().nullable()();
  BoolColumn get shareUsage => boolean().withDefault(const Constant(true))();
  TextColumn get analyticsId => text().nullable()();
  BoolColumn get analyticsResetPending =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Habits, Attempts, CheckIns, Clips, Flags])
class StickDatabase extends _$StickDatabase {
  StickDatabase() : debugUpgradeFault = null, super(_openProduction());

  StickDatabase.forTesting(super.e, {this.debugUpgradeFault});

  /// Tests only: runs inside the 1→2 upgrade after every table was rebuilt,
  /// to simulate a crash half way.
  @visibleForTesting
  final Future<void> Function()? debugUpgradeFault;

  @override
  int get schemaVersion => 4;

  /// Every column schema 1 declares, per table.
  static const _schema1Columns = {
    'habits': [
      'id',
      'name',
      'tiny',
      'why',
      'reminder_minutes',
      'created_at',
      'emoji',
      'template_id',
      'quiz_quit_day',
      'quiz_reason',
    ],
    'attempts': [
      'number',
      'start_day',
      'quit_target',
      'first_miss_day',
      'resumed_day',
      'final_day',
      'ended_day',
    ],
    'check_ins': ['id', 'day', 'attempt', 'tiny'],
    'clips': [
      'id',
      'type',
      'path',
      'attempt',
      'recorded_at',
      'day_number',
      'duration_ms',
    ],
    'flags': [
      'id',
      'day4_celebrated',
      'last_weekly_replay_day_number',
      'home_style',
      'check_in_mode',
      'tips_seen',
    ],
  };

  /// Columns only schema 2 has: a file holding any of them is never pre-1.1.
  static const _schema2Markers = {
    'attempts': 'habit_id',
    'check_ins': 'habit_id',
    'clips': 'habit_id',
    'flags': 'selected_habit_id',
  };

  /// True for a schema 1 file from before 1.1: those builds also said
  /// schema 1 but lacked columns added since. Tables that don't exist are
  /// not counted. A file with any schema 2 column is never pre-1.1, so a
  /// half-upgraded file can't be mistaken for one and wiped.
  @visibleForTesting
  Future<bool> isPre11() async {
    final columns = <String, Set<String>>{};
    for (final table in _schema1Columns.keys) {
      final rows = await customSelect('PRAGMA table_info("$table")').get();
      if (rows.isEmpty) continue;
      columns[table] = rows.map((r) => r.read<String>('name')).toSet();
    }
    for (final e in _schema2Markers.entries) {
      if (columns[e.key]?.contains(e.value) ?? false) return false;
    }
    for (final e in _schema1Columns.entries) {
      final have = columns[e.key];
      if (have == null) continue;
      if (e.value.any((c) => !have.contains(c))) return true;
    }
    return false;
  }

  /// 1.1 → 1.2: every row becomes habit 1's; the per-habit flags move from
  /// the global row to the habit (weekly replay) and its attempts (wall).
  ///
  /// One transaction: drift sets `user_version` only after this returns and
  /// each [Migrator.alterTable] commits on its own, so without it a crash
  /// half way would leave a half-upgraded file behind (nested transactions
  /// become savepoints).
  Future<void> _from1To2(Migrator m) => transaction(() => _from1To2Body(m));

  Future<void> _from1To2Body(Migrator m) async {
    // Only the developer's phone ever had a pre-1.1 file (Android Auto
    // Backup can restore one after a reinstall): start over.
    if (await isPre11()) {
      for (final t in allTables) {
        await customStatement('DROP TABLE IF EXISTS "${t.actualTableName}"');
      }
      await m.createAll();
      return;
    }

    final old = await customSelect(
      'SELECT day4_celebrated, last_weekly_replay_day_number '
      'FROM flags WHERE id = 1',
    ).getSingleOrNull();
    final day4Celebrated = (old?.read<int?>('day4_celebrated') ?? 0) != 0;
    final lastWeekly = old?.read<int?>('last_weekly_replay_day_number');

    await m.alterTable(
      TableMigration(
        habits,
        newColumns: [
          habits.archived,
          habits.position,
          habits.lastWeeklyReplayDayNumber,
          habits.dayFourteenShown,
        ],
      ),
    );
    await m.alterTable(
      TableMigration(
        attempts,
        columnTransformer: {attempts.habitId: const Constant(1)},
        newColumns: [attempts.wallCelebrated],
      ),
    );
    await m.alterTable(
      TableMigration(
        checkIns,
        columnTransformer: {checkIns.habitId: const Constant(1)},
      ),
    );
    // Kept clips (attempt 0) belong to the only habit too. With no habit
    // (a fresh start that kept clips, setup not finished) they belong to
    // none: habit 0, which the next new habit adopts.
    final hasHabit1 =
        await customSelect('SELECT 1 FROM habits WHERE id = 1')
            .getSingleOrNull() !=
        null;
    await m.alterTable(
      TableMigration(
        clips,
        columnTransformer: {clips.habitId: Constant(hasHabit1 ? 1 : 0)},
      ),
    );
    await m.alterTable(
      TableMigration(
        flags,
        newColumns: [
          flags.selectedHabitId,
          flags.freeHabitId,
          flags.freeSwitchUsed,
          flags.proSource,
          flags.proCheckedAt,
          flags.shareUsage,
          flags.analyticsId,
          flags.analyticsResetPending,
        ],
      ),
    );

    // Already past day 14 before updating (any attempt, open or ended):
    // no late "Day 14" share card. Exactly 14 stays unmarked.
    await customStatement(
      'UPDATE habits SET day_fourteen_shown = 1 WHERE id IN ('
      'SELECT habit_id FROM check_ins GROUP BY habit_id, attempt '
      'HAVING COUNT(*) > 14)',
    );

    await debugUpgradeFault?.call();

    final habit1 = await (select(
      habits,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    if (habit1 == null) return;
    await (update(habits)..where((t) => t.id.equals(1))).write(
      HabitsCompanion(lastWeeklyReplayDayNumber: Value(lastWeekly)),
    );
    await into(flags).insert(
      const FlagsCompanion(id: Value(1), selectedHabitId: Value(1)),
      onConflict: DoUpdate(
        (_) => const FlagsCompanion(selectedHabitId: Value(1)),
      ),
    );

    if (!day4Celebrated) return;
    // Testers saw the one-time day-4 screen: don't show the wall moment
    // again on an attempt that is already past it.
    await (update(attempts)
          ..where((t) => t.habitId.equals(1) & t.endedDay.isNotNull()))
        .write(const AttemptsCompanion(wallCelebrated: Value(true)));
    final open = await (select(
      attempts,
    )..where((t) => t.habitId.equals(1) & t.endedDay.isNull())).get();
    for (final a in open) {
      final count =
          await (selectOnly(checkIns)
                ..addColumns([checkIns.id.count()])
                ..where(
                  checkIns.habitId.equals(1) &
                      checkIns.attempt.equals(a.number),
                ))
              .map((r) => r.read(checkIns.id.count()) ?? 0)
              .getSingle();
      if (count + 1 > a.quitTarget) {
        await (update(attempts)
              ..where((t) => t.habitId.equals(1) & t.number.equals(a.number)))
            .write(const AttemptsCompanion(wallCelebrated: Value(true)));
      }
    }
  }

  Future<void> _from2To3(Migrator m) => transaction(() => _from2To3Body(m));

  Future<void> _from2To3Body(Migrator m) async {
    final cols = await customSelect('PRAGMA table_info("flags")').get();
    final hasShareUsage = cols.any(
      (r) => r.read<String>('name') == 'share_usage',
    );
    if (!hasShareUsage) {
      await m.addColumn(flags, flags.shareUsage);
    }
  }

  Future<void> _from3To4(Migrator m) => transaction(() => _from3To4Body(m));

  Future<void> _from3To4Body(Migrator m) async {
    final cols = await customSelect('PRAGMA table_info("flags")').get();
    final names = cols.map((r) => r.read<String>('name')).toSet();
    if (!names.contains('analytics_id')) {
      await m.addColumn(flags, flags.analyticsId);
    }
    if (!names.contains('analytics_reset_pending')) {
      await m.addColumn(flags, flags.analyticsResetPending);
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // One explicit step per version (dump each schema to drift_schemas/).
    // Failing loudly beats drift's silent default for a version nobody
    // wrote a step for.
    onUpgrade: (m, from, to) async {
      if (from == 1 && to == 2) return _from1To2(m);
      if (from == 2 && to == 3) return _from2To3(m);
      if (from == 3 && to == 4) return _from3To4(m);
      if (from == 1 && to == 3) {
        return transaction(() async {
          await _from1To2Body(m);
          await _from2To3Body(m);
        });
      }
      if (from == 2 && to == 4) {
        return transaction(() async {
          await _from2To3Body(m);
          await _from3To4Body(m);
        });
      }
      if (from == 1 && to == 4) {
        return transaction(() async {
          await _from1To2Body(m);
          await _from2To3Body(m);
          await _from3To4Body(m);
        });
      }
      throw UnsupportedError('No migration from schema version $from to $to');
    },
  );
}

QueryExecutor _openProduction() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    return NativeDatabase.createInBackground(
      File(p.join(dir.path, 'stick.sqlite')),
    );
  });
}
