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

/// The newest non-archived habit whose current day is below
/// [nudgeBelowDay], or null.
Habit? nudgeHabit(List<Habit> habits, Map<int, HomeState> homes) {
  Habit? best;
  for (final h in habits) {
    if (h.archived) continue;
    final home = homes[h.id];
    if (home == null || home.dayNumber >= nudgeBelowDay) continue;
    if (best == null) {
      best = h;
      continue;
    }
    final c = h.createdAt.compareTo(best.createdAt);
    if (c > 0 || (c == 0 && h.id > best.id)) best = h;
  }
  return best;
}
