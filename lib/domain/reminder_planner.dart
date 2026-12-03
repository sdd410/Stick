import '../data/repository.dart';
import 'daily_lines.dart';
import 'day_clock.dart';
import 'habit_engine.dart';
import 'models.dart';

class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    this.payload,
    this.line,
  });

  final int id;

  /// Local wall-clock time.
  final DateTime at;
  final String title;
  final String body;
  final String? payload;

  /// A daily motivational line, shown when the notification is expanded.
  final String? line;
}

const _firstId = 100;

/// The payload of a "you left yourself a message" reminder: tapping it
/// plays [habitId]'s messages.
String replayPayloadFor(int habitId) => 'replay:$habitId';

/// Reads a reminder payload. Null when it is not a replay. A plain `replay`
/// (scheduled by 1.1) has no habit id: play the selected habit's messages.
({int? habitId})? parseReplayPayload(String? payload) {
  if (payload == 'replay') return (habitId: null);
  if (payload == null || !payload.startsWith('replay:')) return null;
  final id = int.tryParse(payload.substring('replay:'.length));
  return id == null ? null : (habitId: id);
}

/// Ids are `100 * (slot + 1) + k`, so habits in different slots never collide
/// (days is at most 28, under the 100 a slot gets).
///
/// One reminder per day for the next [days] days (28, so a month away from
/// the app still gets nudged), at the habit's reminder time.
///
/// Days after today are planned pessimistically: no further check-ins happen
/// (a check-in happens in the app, which re-plans). The engine decides what
/// each day looks like, so pause and quit-day rules live in one place.
///
/// [named] (set when 2+ habits get reminders) puts the habit's name in the
/// titles that would otherwise not say which habit they are about.
List<PlannedReminder> planReminders(
  Snapshot s,
  DateTime now, {
  int slot = 0,
  int days = 28,
  bool named = false,
}) {
  final today = dayKeyOf(now);
  final previous = previousForQuitDay(s.ended);
  final checkIns = s.currentCheckIns;
  final out = <PlannedReminder>[];
  for (var k = 0; k < days; k++) {
    final key = addDays(today, k);
    final at = _fireTime(key, s.habit.reminderMinutes);
    if (k == 0 && (checkIns.any((c) => c.day == key) || !at.isAfter(now))) {
      continue;
    }
    final state = computeHomeState(
      habit: s.habit,
      attempt: s.current,
      previous: previous,
      checkIns: checkIns,
      clips: s.clips,
      flags: s.flags,
      today: key,
    );
    out.add(_reminderFor(_firstId * (slot + 1) + k, at, s, state, key, named));
  }
  return out;
}

/// Reminders for every habit in [habits], each in its own slot (its index).
/// With 2+ habits the titles say which habit they are about.
List<PlannedReminder> planAllReminders(List<Snapshot> habits, DateTime now) => [
  for (var slot = 0; slot < habits.length; slot++)
    ...planReminders(habits[slot], now, slot: slot, named: habits.length > 1),
];

/// Reminder times before 3 am belong to the previous day key, so they fire on
/// the next calendar date.
DateTime _fireTime(DayKey key, int minutes) {
  final p = key.split('-').map(int.parse).toList();
  final extra = minutes < 180 ? 1 : 0;
  return DateTime(p[0], p[1], p[2] + extra, minutes ~/ 60, minutes % 60);
}

PlannedReminder _reminderFor(
  int id,
  DateTime at,
  Snapshot s,
  HomeState h,
  DayKey key,
  bool named,
) {
  final tiny = tinyLine(s.habit);
  final n = h.dayNumber;
  final name = s.habit.name;
  // "Walk · Day 3..." when several habits remind, else today's wording.
  String day(String rest) => named ? '$name · Day $rest' : 'Day $rest';
  if (h.paused) {
    if (s.clips.isNotEmpty) {
      return PlannedReminder(
        id: id,
        at: at,
        title: named
            ? '$name: you left yourself a message'
            : 'You left yourself a message',
        body: 'Day $n · paused. Tap to hear it.',
        payload: replayPayloadFor(s.habit.id),
      );
    }
    return PlannedReminder(
      id: id,
      at: at,
      title: day('$n · paused'),
      body: 'Pick it back up. $tiny',
    );
  }
  if (h.rescue == RescueReason.quitDay) {
    return h.lastQuitDay == null
        ? PlannedReminder(
            id: id,
            at: at,
            title: day('3. This is where most people quit. Not you.'),
            body: tiny,
          )
        : PlannedReminder(
            id: id,
            at: at,
            title: day('$n. Last time you stopped here.'),
            body: 'Not this time. $tiny',
          );
  }
  return PlannedReminder(
    id: id,
    at: at,
    title: 'Day $n of ${s.habit.name}',
    body: 'Show up today. $tiny',
    line: dailyLineFor(key),
  );
}
