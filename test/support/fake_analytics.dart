import 'package:stick/domain/analytics_events.dart';
import 'package:stick/services/analytics.dart';

class FakeAnalytics implements Analytics {
  FakeAnalytics({this.throwOnTrack = false, this.throwOnId = false});

  final List<AnalyticsEvent> events = [];
  final Map<String, Object> superProps = {};
  bool? enabled;
  int setUpCount = 0;
  bool throwOnTrack;
  String id = 'id-1';
  int resetCount = 0;
  bool throwOnId;

  @override
  Future<void> start({required bool enabled}) async {
    this.enabled = enabled;
    if (enabled && setUpCount == 0) {
      setUpCount++;
    }
  }

  @override
  Future<void> setEnabled(bool on) async {
    enabled = on;
    if (on && setUpCount == 0) {
      setUpCount++;
    }
  }

  @override
  Future<void> track(AnalyticsEvent e) async {
    if (throwOnTrack) throw StateError('boom');
    if (enabled != true) return;
    events.add(e);
  }

  @override
  Future<void> setSuperProps(Map<String, Object> props) async {
    if (enabled != true) return;
    superProps.addAll(props);
  }

  @override
  Future<String?> anonymousId() async {
    if (throwOnId) throw StateError('boom');
    if (setUpCount == 0 || enabled != true) return null;
    return id;
  }

  @override
  Future<void> resetId() async {
    resetCount++;
    id = 'id-${resetCount + 1}';
  }
}
