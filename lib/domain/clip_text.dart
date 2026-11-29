/// Text for the voice replay card.
library;

const _ones = [
  'ZERO', 'ONE', 'TWO', 'THREE', 'FOUR', 'FIVE', 'SIX', 'SEVEN', 'EIGHT',
  'NINE', 'TEN', 'ELEVEN', 'TWELVE', 'THIRTEEN', 'FOURTEEN', 'FIFTEEN',
  'SIXTEEN', 'SEVENTEEN', 'EIGHTEEN', 'NINETEEN', //
];
const _tens = [
  '', '', 'TWENTY', 'THIRTY', 'FORTY', 'FIFTY', 'SIXTY', 'SEVENTY', 'EIGHTY',
  'NINETY', //
];
const _months = [
  'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV',
  'DEC', //
];

String _words(int n) {
  if (n < 20) return _ones[n];
  final t = _tens[n ~/ 10];
  return n % 10 == 0 ? t : '$t-${_ones[n % 10]}';
}

/// "DAY FIVE YOU": words for 1-99, digits otherwise.
String dayLabel(int day) =>
    'DAY ${day >= 1 && day <= 99 ? _words(day) : '$day'} YOU';

/// "m:ss".
String clipTime(Duration d) {
  final s = d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// "12 NOV · ATTEMPT 2", or just "12 NOV" when attempt is 0.
String clipMeta(DateTime at, int attempt) {
  final date = '${at.day} ${_months[at.month - 1]}';
  return attempt > 0 ? '$date · ATTEMPT $attempt' : date;
}
