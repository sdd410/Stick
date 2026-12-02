import 'package:flutter/foundation.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import '../domain/analytics_events.dart';

/// Anonymous analytics interface owned by [StickController].
abstract class Analytics {
  /// Called once at startup after flags are read. `enabled=false` means
  /// PostHog is NOT set up at all.
  Future<void> start({required bool enabled});
  Future<void> setEnabled(bool on);
  Future<void> track(AnalyticsEvent e);
  Future<void> setSuperProps(Map<String, Object> props);
}

class NoopAnalytics implements Analytics {
  const NoopAnalytics();

  @override
  Future<void> start({required bool enabled}) async {}

  @override
  Future<void> setEnabled(bool on) async {}

  @override
  Future<void> track(AnalyticsEvent e) async {}

  @override
  Future<void> setSuperProps(Map<String, Object> props) async {}
}

class PostHogAnalytics implements Analytics {
  PostHogAnalytics(this.apiKey);

  final String apiKey;
  bool _setUp = false;
  bool _enabled = false;

  /// Becomes `true` once [Posthog.setup] has succeeded so [PostHogWidget] can
  /// mount after async startup (or when analytics is enabled later).
  final ValueNotifier<bool> ready = ValueNotifier<bool>(false);

  @visibleForTesting
  static PostHogConfig configFor(String key) {
    final config = PostHogConfig(key)
      ..host = 'https://eu.i.posthog.com'
      ..captureApplicationLifecycleEvents = true
      ..personProfiles = PostHogPersonProfiles.identifiedOnly
      ..sessionReplay = true
      ..debug = false;
    config.sessionReplayConfig
      ..maskAllTexts = true
      ..maskAllImages = true;
    return config;
  }

  Future<void> _setupIfNeeded() async {
    if (_setUp) return;
    await Posthog().setup(configFor(apiKey));
    _setUp = true;
    ready.value = true;
  }

  @override
  Future<void> start({required bool enabled}) async {
    _enabled = enabled;
    if (!enabled) return;
    try {
      await _setupIfNeeded();
    } catch (e) {
      _enabled = false;
      debugPrint('Analytics start failed: $e');
    }
  }

  @override
  Future<void> setEnabled(bool on) async {
    if (on) {
      try {
        if (!_setUp) {
          await _setupIfNeeded();
        } else {
          await Posthog().optIn();
        }
        _enabled = true;
      } catch (e) {
        debugPrint('Analytics enable failed: $e');
      }
      return;
    }
    _enabled = false;
    if (!_setUp) return;
    try {
      await Posthog().optOut();
    } catch (e) {
      debugPrint('Analytics disable failed: $e');
    }
  }

  @override
  Future<void> track(AnalyticsEvent e) async {
    if (!_enabled || !_setUp) return;
    try {
      await Posthog().capture(eventName: e.name, properties: e.props);
    } catch (e) {
      debugPrint('Analytics track failed: $e');
    }
  }

  @override
  Future<void> setSuperProps(Map<String, Object> props) async {
    if (!_enabled || !_setUp) return;
    for (final entry in props.entries) {
      try {
        await Posthog().register(entry.key, entry.value);
      } catch (e) {
        debugPrint('Analytics register(${entry.key}) failed: $e');
      }
    }
  }
}

Analytics analyticsFor(String key) =>
    key.isEmpty ? const NoopAnalytics() : PostHogAnalytics(key);
