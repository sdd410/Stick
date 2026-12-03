import 'models.dart';

/// The words on the day-14 share card and the caption copied for Instagram.
class ShareText {
  const ShareText({required this.cardLine, required this.caption});

  /// The line printed on the card under the habit.
  final String cardLine;

  /// Copied to the clipboard on Share (Instagram can't be pre-filled).
  final String caption;
}

/// [quitDay] is the person's own wall when known (quiz or learned first
/// miss), else null for the generic "day 3" line.
ShareText shareTextFor({required Habit habit, required int? quitDay}) {
  const tail = 'Built with Stick by @th3_on3guy #stickapp';
  if (quitDay == null) {
    return ShareText(
      cardLine: 'Most people quit by day 3. Not me.',
      caption: '14 days of ${habit.name}. Most people quit by day 3. $tail',
    );
  }
  return ShareText(
    cardLine: 'I used to quit on day $quitDay. Not this time.',
    caption: '14 days of ${habit.name}. I used to quit on day $quitDay. $tail',
  );
}
