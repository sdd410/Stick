import 'package:flutter_test/flutter_test.dart';
import 'package:stick/domain/clip_text.dart';

void main() {
  group('dayLabel', () {
    test('spells out days 1 to 99', () {
      expect(dayLabel(5), 'DAY FIVE YOU');
      expect(dayLabel(14), 'DAY FOURTEEN YOU');
      expect(dayLabel(21), 'DAY TWENTY-ONE YOU');
      expect(dayLabel(40), 'DAY FORTY YOU');
      expect(dayLabel(99), 'DAY NINETY-NINE YOU');
    });

    test('uses digits from 100 and for zero or less', () {
      expect(dayLabel(100), 'DAY 100 YOU');
      expect(dayLabel(0), 'DAY 0 YOU');
    });
  });

  test('clipTime is m:ss', () {
    expect(clipTime(const Duration(seconds: 7)), '0:07');
    expect(clipTime(const Duration(seconds: 65)), '1:05');
    expect(clipTime(const Duration(minutes: 12)), '12:00');
    expect(clipTime(Duration.zero), '0:00');
  });

  test('clipMeta shows date and attempt, no attempt when 0', () {
    expect(clipMeta(DateTime(2026, 11, 12), 2), '12 NOV · ATTEMPT 2');
    expect(clipMeta(DateTime(2026, 1, 3), 0), '3 JAN');
  });
}
