import 'package:flutter_test/flutter_test.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:stick/services/analytics.dart';

void main() {
  test('analyticsFor returns NoopAnalytics when key is empty', () {
    expect(analyticsFor(''), isA<NoopAnalytics>());
    expect(analyticsFor('phc_x'), isA<PostHogAnalytics>());
  });

  test('PostHogAnalytics.configFor sets EU host, masked replay, and anonymous profiles', () {
    final config = PostHogAnalytics.configFor('phc_x');
    expect(config.projectToken, 'phc_x');
    expect(config.host, 'https://eu.i.posthog.com');
    expect(config.sessionReplay, isTrue);
    expect(config.sessionReplayConfig.maskAllTexts, isTrue);
    expect(config.sessionReplayConfig.maskAllImages, isTrue);
    expect(config.captureApplicationLifecycleEvents, isTrue);
    expect(config.personProfiles, PostHogPersonProfiles.identifiedOnly);
    expect(config.debug, isFalse);
  });
}
