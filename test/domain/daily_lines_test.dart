import 'package:flutter_test/flutter_test.dart';
import 'package:stick/domain/daily_lines.dart';
import 'package:stick/domain/day_clock.dart';

void main() {
  test('there are 120 lines, none over 70 characters, no duplicates', () {
    expect(dailyLines, hasLength(120));
    expect(dailyLines.every((l) => l.length <= 70), isTrue);
    expect(dailyLines.toSet(), hasLength(120));
  });

  test('consecutive days get different lines and day 120 wraps to day 0', () {
    expect(dailyLineFor('2026-01-01'), dailyLines[0]);
    expect(dailyLineFor('2026-01-02'), dailyLines[1]);
    expect(dailyLineFor(addDays('2026-01-01', 120)), dailyLines[0]);
  });

  test('days before the epoch still pick a valid line', () {
    expect(dailyLineFor('2025-12-31'), dailyLines[119]);
  });
}
