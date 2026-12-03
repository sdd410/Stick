import 'package:flutter_test/flutter_test.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/domain/share_card.dart';

final walk = Habit(
  id: 1,
  name: 'Walk',
  tiny: null,
  why: 'x',
  reminderMinutes: 1140,
  createdAt: DateTime(2026, 11, 1),
);

void main() {
  test('known quit day text and caption', () {
    final t = shareTextFor(habit: walk, quitDay: 7);
    expect(t.cardLine, 'I used to quit on day 7. Not this time.');
    expect(
      t.caption,
      '14 days of Walk. I used to quit on day 7. '
      'Built with Stick by @th3_on3guy #stickapp',
    );
  });

  test('unknown quit day falls back to day 3', () {
    final t = shareTextFor(habit: walk, quitDay: null);
    expect(t.cardLine, 'Most people quit by day 3. Not me.');
    expect(
      t.caption,
      '14 days of Walk. Most people quit by day 3. '
      'Built with Stick by @th3_on3guy #stickapp',
    );
  });
}
