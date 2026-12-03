import 'day_clock.dart';
import 'entitlement.dart';
import 'onboarding.dart';

/// Marker so `copyWith` can tell "not passed" from an explicit null.
const Object _keep = Object();

class Habit {
  const Habit({
    required this.id,
    required this.name,
    required this.tiny,
    required this.why,
    required this.reminderMinutes,
    required this.createdAt,
    this.emoji = defaultEmoji,
    this.templateId,
    this.quizQuitDay,
    this.quizReason,
    this.archived = false,
    this.position = 0,
    this.lastWeeklyReplayDayNumber,
    this.dayFourteenShown = false,
  });

  /// Assigned by the repository; pass 0 when creating.
  final int id;
  final String name;
  final String? tiny;
  final String why;
  final int reminderMinutes;
  final DateTime createdAt;
  final String emoji;

  /// The onboarding template it came from, or null when typed by hand.
  final String? templateId;

  /// Onboarding quiz answers (wording only; null when skipped or pre-1.1).
  final QuitDayAnswer? quizQuitDay;
  final QuitReason? quizReason;

  /// Left Home and stopped its reminders; its history stays.
  final bool archived;

  /// Order in the habit list (lowest first).
  final int position;

  /// The day number the weekly replay was last shown on (per attempt).
  final int? lastWeeklyReplayDayNumber;
  final bool dayFourteenShown;

  Habit copyWith({
    int? id,
    String? name,
    Object? tiny = _keep,
    String? why,
    int? reminderMinutes,
    DateTime? createdAt,
    String? emoji,
    Object? templateId = _keep,
    Object? quizQuitDay = _keep,
    Object? quizReason = _keep,
    bool? archived,
    int? position,
    Object? lastWeeklyReplayDayNumber = _keep,
    bool? dayFourteenShown,
  }) => Habit(
    id: id ?? this.id,
    name: name ?? this.name,
    tiny: identical(tiny, _keep) ? this.tiny : tiny as String?,
    why: why ?? this.why,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    createdAt: createdAt ?? this.createdAt,
    emoji: emoji ?? this.emoji,
    templateId: identical(templateId, _keep)
        ? this.templateId
        : templateId as String?,
    quizQuitDay: identical(quizQuitDay, _keep)
        ? this.quizQuitDay
        : quizQuitDay as QuitDayAnswer?,
    quizReason: identical(quizReason, _keep)
        ? this.quizReason
        : quizReason as QuitReason?,
    archived: archived ?? this.archived,
    position: position ?? this.position,
    lastWeeklyReplayDayNumber: identical(lastWeeklyReplayDayNumber, _keep)
        ? this.lastWeeklyReplayDayNumber
        : lastWeeklyReplayDayNumber as int?,
    dayFourteenShown: dayFourteenShown ?? this.dayFourteenShown,
  );

  @override
  bool operator ==(Object other) =>
      other is Habit &&
      other.id == id &&
      other.name == name &&
      other.tiny == tiny &&
      other.why == why &&
      other.reminderMinutes == reminderMinutes &&
      other.createdAt == createdAt &&
      other.emoji == emoji &&
      other.templateId == templateId &&
      other.quizQuitDay == quizQuitDay &&
      other.quizReason == quizReason &&
      other.archived == archived &&
      other.position == position &&
      other.lastWeeklyReplayDayNumber == lastWeeklyReplayDayNumber &&
      other.dayFourteenShown == dayFourteenShown;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    tiny,
    why,
    reminderMinutes,
    createdAt,
    emoji,
    templateId,
    quizQuitDay,
    quizReason,
    archived,
    position,
    lastWeeklyReplayDayNumber,
    dayFourteenShown,
  );
}

class Attempt {
  const Attempt({
    required this.number,
    required this.startDay,
    required this.quitTarget,
    this.firstMissDay,
    this.resumedDay,
    this.finalDay,
    this.endedDay,
    this.wallCelebrated = false,
  });

  final int number;
  final DayKey startDay;
  final int quitTarget;
  final int? firstMissDay;
  final DayKey? resumedDay;
  final int? finalDay;
  final DayKey? endedDay;

  /// The "past your wall" moment was shown for this attempt.
  final bool wallCelebrated;

  Attempt copyWith({
    int? number,
    DayKey? startDay,
    int? quitTarget,
    Object? firstMissDay = _keep,
    Object? resumedDay = _keep,
    Object? finalDay = _keep,
    Object? endedDay = _keep,
    bool? wallCelebrated,
  }) => Attempt(
    number: number ?? this.number,
    startDay: startDay ?? this.startDay,
    quitTarget: quitTarget ?? this.quitTarget,
    firstMissDay: identical(firstMissDay, _keep)
        ? this.firstMissDay
        : firstMissDay as int?,
    resumedDay: identical(resumedDay, _keep)
        ? this.resumedDay
        : resumedDay as DayKey?,
    finalDay: identical(finalDay, _keep) ? this.finalDay : finalDay as int?,
    endedDay: identical(endedDay, _keep) ? this.endedDay : endedDay as DayKey?,
    wallCelebrated: wallCelebrated ?? this.wallCelebrated,
  );

  @override
  bool operator ==(Object other) =>
      other is Attempt &&
      other.number == number &&
      other.startDay == startDay &&
      other.quitTarget == quitTarget &&
      other.firstMissDay == firstMissDay &&
      other.resumedDay == resumedDay &&
      other.finalDay == finalDay &&
      other.endedDay == endedDay &&
      other.wallCelebrated == wallCelebrated;

  @override
  int get hashCode => Object.hash(
    number,
    startDay,
    quitTarget,
    firstMissDay,
    resumedDay,
    finalDay,
    endedDay,
    wallCelebrated,
  );
}

class CheckIn {
  const CheckIn({required this.day, required this.attempt, required this.tiny});

  final DayKey day;
  final int attempt;
  final bool tiny;

  CheckIn copyWith({DayKey? day, int? attempt, bool? tiny}) => CheckIn(
    day: day ?? this.day,
    attempt: attempt ?? this.attempt,
    tiny: tiny ?? this.tiny,
  );

  @override
  bool operator ==(Object other) =>
      other is CheckIn &&
      other.day == day &&
      other.attempt == attempt &&
      other.tiny == tiny;

  @override
  int get hashCode => Object.hash(day, attempt, tiny);
}

enum ClipType { voice, video }

class Clip {
  const Clip({
    required this.id,
    required this.type,
    required this.path,
    required this.recordedAt,
    required this.dayNumber,
    required this.durationMs,
    required this.attempt,
  });

  final int id;
  final ClipType type;
  final String path;
  final DateTime recordedAt;
  final int dayNumber;
  final int durationMs;

  /// Attempt number it was recorded in; 0 when kept across a fresh start.
  final int attempt;

  Clip copyWith({
    int? id,
    ClipType? type,
    String? path,
    DateTime? recordedAt,
    int? dayNumber,
    int? durationMs,
    int? attempt,
  }) => Clip(
    id: id ?? this.id,
    type: type ?? this.type,
    path: path ?? this.path,
    recordedAt: recordedAt ?? this.recordedAt,
    dayNumber: dayNumber ?? this.dayNumber,
    durationMs: durationMs ?? this.durationMs,
    attempt: attempt ?? this.attempt,
  );

  @override
  bool operator ==(Object other) =>
      other is Clip &&
      other.id == id &&
      other.type == type &&
      other.path == path &&
      other.recordedAt == recordedAt &&
      other.dayNumber == dayNumber &&
      other.durationMs == durationMs &&
      other.attempt == attempt;

  @override
  int get hashCode =>
      Object.hash(id, type, path, recordedAt, dayNumber, durationMs, attempt);
}

enum HomeStyle { bigNumber, road }

/// How the user marks a day done on Home.
enum CheckInMode { slide, tap }

class Flags {
  const Flags({
    required this.homeStyle,
    this.checkInMode = CheckInMode.slide,
    this.tipsSeen = false,
    this.selectedHabitId,
    this.freeHabitId,
    this.freeSwitchUsed = false,
    this.proSource,
    this.proCheckedAt,
    this.shareUsage = true,
    this.analyticsId,
    this.analyticsResetPending = false,
  });

  final HomeStyle homeStyle;
  final CheckInMode checkInMode;

  /// The one-time Home tips were dismissed.
  final bool tipsSeen;

  /// The habit Home shows, or null when there is none.
  final int? selectedHabitId;

  /// The habit that stays usable when Pro ends.
  final int? freeHabitId;

  /// The free user's one change of usable habit was spent (Pro resets it).
  final bool freeSwitchUsed;

  /// The last stored Pro result (null = free) and when Play confirmed it.
  final ProSource? proSource;
  final DateTime? proCheckedAt;

  /// Whether anonymous usage analytics and masked replays are enabled.
  final bool shareUsage;

  /// Last known PostHog distinct ID, saved so deletion works while sharing is off.
  final String? analyticsId;

  /// True after a deletion email until PostHog resets the distinct ID.
  final bool analyticsResetPending;

  Flags copyWith({
    HomeStyle? homeStyle,
    CheckInMode? checkInMode,
    bool? tipsSeen,
    Object? selectedHabitId = _keep,
    Object? freeHabitId = _keep,
    bool? freeSwitchUsed,
    Object? proSource = _keep,
    Object? proCheckedAt = _keep,
    bool? shareUsage,
    Object? analyticsId = _keep,
    bool? analyticsResetPending,
  }) => Flags(
    homeStyle: homeStyle ?? this.homeStyle,
    checkInMode: checkInMode ?? this.checkInMode,
    tipsSeen: tipsSeen ?? this.tipsSeen,
    selectedHabitId: identical(selectedHabitId, _keep)
        ? this.selectedHabitId
        : selectedHabitId as int?,
    freeHabitId: identical(freeHabitId, _keep)
        ? this.freeHabitId
        : freeHabitId as int?,
    freeSwitchUsed: freeSwitchUsed ?? this.freeSwitchUsed,
    proSource: identical(proSource, _keep)
        ? this.proSource
        : proSource as ProSource?,
    proCheckedAt: identical(proCheckedAt, _keep)
        ? this.proCheckedAt
        : proCheckedAt as DateTime?,
    shareUsage: shareUsage ?? this.shareUsage,
    analyticsId: identical(analyticsId, _keep)
        ? this.analyticsId
        : analyticsId as String?,
    analyticsResetPending: analyticsResetPending ?? this.analyticsResetPending,
  );

  @override
  bool operator ==(Object other) =>
      other is Flags &&
      other.homeStyle == homeStyle &&
      other.checkInMode == checkInMode &&
      other.tipsSeen == tipsSeen &&
      other.selectedHabitId == selectedHabitId &&
      other.freeHabitId == freeHabitId &&
      other.freeSwitchUsed == freeSwitchUsed &&
      other.proSource == proSource &&
      other.proCheckedAt == proCheckedAt &&
      other.shareUsage == shareUsage &&
      other.analyticsId == analyticsId &&
      other.analyticsResetPending == analyticsResetPending;

  @override
  int get hashCode => Object.hash(
    homeStyle,
    checkInMode,
    tipsSeen,
    selectedHabitId,
    freeHabitId,
    freeSwitchUsed,
    proSource,
    proCheckedAt,
    shareUsage,
    analyticsId,
    analyticsResetPending,
  );
}

/// The flags of a database without a flags row.
const defaultFlags = Flags(homeStyle: HomeStyle.bigNumber);

enum RescueReason { none, quitDay, paused, afterMiss }

class HomeState {
  const HomeState({
    required this.attemptNumber,
    required this.dayNumber,
    required this.checkedInToday,
    required this.paused,
    required this.rescue,
    required this.quitTarget,
    required this.lastQuitDay,
    required this.showWall,
    required this.wallKnown,
    required this.weeklyReplayDue,
    required this.clipPrompt,
    required this.firstMissToRecord,
    this.showDayFourteen = false,
  });

  final int attemptNumber;
  final int dayNumber;
  final bool checkedInToday;
  final bool paused;
  final RescueReason rescue;
  final int quitTarget;
  final int? lastQuitDay;
  final bool showWall;

  /// True when the wall is the person's own quit day (a learned miss or a
  /// quiz answer), false when it falls back to "day 3".
  final bool wallKnown;
  final bool weeklyReplayDue;
  final bool clipPrompt;
  final int? firstMissToRecord;

  /// Once per habit: the check-in that makes 14 done shows the share card.
  final bool showDayFourteen;

  HomeState copyWith({
    int? attemptNumber,
    int? dayNumber,
    bool? checkedInToday,
    bool? paused,
    RescueReason? rescue,
    int? quitTarget,
    Object? lastQuitDay = _keep,
    bool? showWall,
    bool? wallKnown,
    bool? weeklyReplayDue,
    bool? clipPrompt,
    Object? firstMissToRecord = _keep,
    bool? showDayFourteen,
  }) => HomeState(
    attemptNumber: attemptNumber ?? this.attemptNumber,
    dayNumber: dayNumber ?? this.dayNumber,
    checkedInToday: checkedInToday ?? this.checkedInToday,
    paused: paused ?? this.paused,
    rescue: rescue ?? this.rescue,
    quitTarget: quitTarget ?? this.quitTarget,
    lastQuitDay: identical(lastQuitDay, _keep)
        ? this.lastQuitDay
        : lastQuitDay as int?,
    showWall: showWall ?? this.showWall,
    wallKnown: wallKnown ?? this.wallKnown,
    weeklyReplayDue: weeklyReplayDue ?? this.weeklyReplayDue,
    clipPrompt: clipPrompt ?? this.clipPrompt,
    firstMissToRecord: identical(firstMissToRecord, _keep)
        ? this.firstMissToRecord
        : firstMissToRecord as int?,
    showDayFourteen: showDayFourteen ?? this.showDayFourteen,
  );

  @override
  bool operator ==(Object other) =>
      other is HomeState &&
      other.attemptNumber == attemptNumber &&
      other.dayNumber == dayNumber &&
      other.checkedInToday == checkedInToday &&
      other.paused == paused &&
      other.rescue == rescue &&
      other.quitTarget == quitTarget &&
      other.lastQuitDay == lastQuitDay &&
      other.showWall == showWall &&
      other.wallKnown == wallKnown &&
      other.weeklyReplayDue == weeklyReplayDue &&
      other.clipPrompt == clipPrompt &&
      other.firstMissToRecord == firstMissToRecord &&
      other.showDayFourteen == showDayFourteen;

  @override
  int get hashCode => Object.hash(
    attemptNumber,
    dayNumber,
    checkedInToday,
    paused,
    rescue,
    quitTarget,
    lastQuitDay,
    showWall,
    wallKnown,
    weeklyReplayDue,
    clipPrompt,
    firstMissToRecord,
    showDayFourteen,
  );
}
