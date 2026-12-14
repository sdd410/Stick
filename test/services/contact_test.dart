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
    expect(u.toString(), isNot(contains('+')));
    expect(u.toString(), contains('%20'));
    expect(u.toString(), contains('%26'));
  });

  test('deletionMailto', () {
    final u = deletionMailto(anonymousId: 'abc-123', appVersion: '1.2.4');
    expect(u.scheme, 'mailto');
    expect(u.path, 'oneguyatwork@gmail.com');
    expect(u.queryParameters['subject'], 'Stick: delete my usage data');
    expect(
      u.queryParameters['body'],
      'Please delete the usage data for this anonymous ID:\n'
      'abc-123\n\n'
      'Stick 1.2.4',
    );
    expect(u.toString(), isNot(contains('+')));
    expect(u.toString(), contains('%20'));
  });

  test('constants', () {
    expect(feedbackEmail, 'oneguyatwork@gmail.com');
    expect(instagramUrl, 'https://www.instagram.com/th3_on3guy/');
  });
}
