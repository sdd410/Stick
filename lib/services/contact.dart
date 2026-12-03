import 'package:url_launcher/url_launcher.dart';

const feedbackEmail = 'oneguyatwork@gmail.com';
const instagramUrl = 'https://www.instagram.com/th3_on3guy/';

/// Opens a link outside the app. Returns false when nothing could handle it.
typedef LinkOpener = Future<bool> Function(Uri uri);

/// The real opener. Never throws: a missing handler is just `false`.
Future<bool> openExternalLink(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// A mailto link for a feature idea. The body ends with the app and Android
/// versions so the developer knows what the sender runs.
Uri feedbackMailto({
  required String text,
  required String appVersion,
  required String androidVersion,
}) => Uri(
  scheme: 'mailto',
  path: feedbackEmail,
  queryParameters: {
    'subject': 'Stick idea',
    'body': '$text\n\nStick $appVersion · Android $androidVersion',
  },
);

/// A mailto link asking the developer to delete the usage data for
/// [anonymousId].
Uri deletionMailto({required String anonymousId, required String appVersion}) =>
    Uri(
      scheme: 'mailto',
      path: feedbackEmail,
      queryParameters: {
        'subject': 'Stick: delete my usage data',
        'body':
            'Please delete the usage data for this anonymous ID:\n'
            '$anonymousId\n\n'
            'Stick $appVersion',
      },
    );
