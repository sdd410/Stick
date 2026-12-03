import 'entitlement.dart';
import 'models.dart';

/// Pro: every non-archived habit. Free: [freeHabitId] if it is a non-archived
/// habit, else the oldest non-archived one (createdAt, then id).
Set<int> usableHabitIds({
  required List<Habit> habits,
  required Entitlement entitlement,
  required int? freeHabitId,
}) {
  final live = [
    for (final h in habits)
      if (!h.archived) h,
  ];
  if (live.isEmpty) return {};
  if (entitlement.isPro) return {for (final h in live) h.id};
  if (freeHabitId != null && live.any((h) => h.id == freeHabitId)) {
    return {freeHabitId};
  }
  live.sort((a, b) {
    final c = a.createdAt.compareTo(b.createdAt);
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  return {live.first.id};
}

/// Below this day number, adding a habit shows the goal-hopping nudge.
const nudgeBelowDay = 14;

/// The newest non-archived habit (createdAt, then id) when its current day
/// is below [nudgeBelowDay], else null. Older habits don't count.
Habit? nudgeHabit(List<Habit> habits, Map<int, HomeState> homes) {
  Habit? newest;
  for (final h in habits) {
    if (h.archived) continue;
    if (newest == null) {
      newest = h;
      continue;
    }
    final c = h.createdAt.compareTo(newest.createdAt);
    if (c > 0 || (c == 0 && h.id > newest.id)) newest = h;
  }
  if (newest == null) return null;
  final home = homes[newest.id];
  if (home == null || home.dayNumber >= nudgeBelowDay) return null;
  return newest;
}

/// The habit a short setup copies the quiz answers and reminder time from:
/// the oldest one (lowest id), archived ones included.
Habit? firstHabit(List<Habit> habits) {
  Habit? first;
  for (final h in habits) {
    if (first == null || h.id < first.id) first = h;
  }
  return first;
}
