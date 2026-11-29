import 'package:flutter_test/flutter_test.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/domain/habit_access.dart';
import 'package:stick/domain/models.dart';

Habit h(int id, {int day = 1, bool archived = false}) => Habit(
  id: id,
  name: 'h$id',
  tiny: null,
  why: '',
  reminderMinutes: 1140,
  createdAt: DateTime(2026, 11, day),
  archived: archived,
);

HomeState home(int day) => HomeState(
  attemptNumber: 1,
  dayNumber: day,
  checkedInToday: false,
  paused: false,
  rescue: RescueReason.none,
  quitTarget: 3,
  lastQuitDay: null,
  showWall: false,
  wallKnown: false,
  weeklyReplayDue: false,
  clipPrompt: false,
  firstMissToRecord: null,
);

void main() {
  const free = Entitlement.free;
  const pro = Entitlement(source: ProSource.lifetime);

  test('free keeps the oldest non-archived habit usable', () {
    expect(
      usableHabitIds(
        habits: [h(2, day: 5), h(1, day: 3), h(3, day: 9)],
        entitlement: free,
        freeHabitId: null,
      ),
      {1},
    );
  });
  test('ties on createdAt go to the lower id', () {
    expect(
      usableHabitIds(
        habits: [h(5), h(4)],
        entitlement: free,
        freeHabitId: null,
      ),
      {4},
    );
  });
  test('free keeps the chosen free habit when it is not archived', () {
    expect(
      usableHabitIds(
        habits: [h(1, day: 1), h(2, day: 2)],
        entitlement: free,
        freeHabitId: 2,
      ),
      {2},
    );
  });
  test('archiving the free habit moves free use to the oldest other', () {
    expect(
      usableHabitIds(
        habits: [h(1, day: 1, archived: true), h(2, day: 2), h(3, day: 3)],
        entitlement: free,
        freeHabitId: 1,
      ),
      {2},
    );
  });
  test('a freeHabitId that no longer exists falls back to the oldest', () {
    expect(
      usableHabitIds(
        habits: [h(2, day: 2), h(3, day: 3)],
        entitlement: free,
        freeHabitId: 1,
      ),
      {2},
    );
  });
  test('pro uses every non-archived habit', () {
    expect(
      usableHabitIds(
        habits: [h(1), h(2, archived: true), h(3)],
        entitlement: pro,
        freeHabitId: 1,
      ),
      {1, 3},
    );
  });
  test('no habits means nothing usable', () {
    expect(
      usableHabitIds(habits: [], entitlement: free, freeHabitId: null),
      isEmpty,
    );
  });
  test('nudgeHabit is the newest habit below day 14, null at day 14', () {
    final habits = [h(1, day: 1), h(2, day: 5), h(3, day: 9, archived: true)];
    expect(nudgeHabit(habits, {1: home(30), 2: home(6)})?.id, 2);
    expect(nudgeHabit(habits, {1: home(30), 2: home(14)}), isNull);
    // Only the newest live habit counts: an older one below 14 does not.
    expect(nudgeHabit(habits, {1: home(5), 2: home(14)}), isNull);
  });

  test('older habit below 14, newest at 20 -> no nudge', () {
    final habits = [h(1, day: 1), h(2, day: 5)];
    expect(nudgeHabit(habits, {1: home(5), 2: home(20)}), isNull);
  });

  test('an archived newest habit is skipped for the nudge', () {
    final habits = [h(1, day: 1), h(2, day: 5, archived: true)];
    expect(nudgeHabit(habits, {1: home(5)})?.id, 1);
  });

  test('firstHabit picks the lowest id, archived included', () {
    expect(firstHabit([h(5, archived: true), h(2), h(9)])?.id, 2);
    expect(firstHabit([h(5, archived: true), h(7)])?.id, 5);
    expect(firstHabit(const []), isNull);
  });
}
