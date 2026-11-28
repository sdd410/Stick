import 'package:flutter_test/flutter_test.dart';
import 'package:stick/services/contact.dart';

void main() {
  test('feedbackMailto encodes the text and appends versions', () {
    final u = feedbackMailto(
      text: 'Dark mode & widgets',
      appVersion: '1.2.0',
      androidVersion: '16',
    );
    expect(u.scheme, 'mailto');
    expect(u.path, 'oneguyatwork@gmail.com');
    expect(u.queryParameters['subject'], 'Stick idea');
    expect(
      u.queryParameters['body'],
      'Dark mode & widgets\n\nStick 1.2.0 · Android 16',
    );
  });

  test('constants', () {
    expect(feedbackEmail, 'oneguyatwork@gmail.com');
    expect(instagramUrl, 'https://www.instagram.com/th3_on3guy/');
  });
}
