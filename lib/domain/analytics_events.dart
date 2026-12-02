/// Catalogue of every anonymous analytics event Stick can emit.
///
/// Pure Dart so the "nothing personal ever leaves the phone" rule can be
/// unit-tested in one place without Flutter or PostHog.
library;

import 'entitlement.dart';
import 'models.dart';
import 'onboarding.dart';
import 'tiers.dart';

/// A single analytics event with a snake_case [name] and flat [props].
class AnalyticsEvent {
  const AnalyticsEvent(this.name, this.props);

  final String name;
  final Map<String, Object> props;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnalyticsEvent &&
          other.name == name &&
          _propsEqual(other.props, props));

  @override
  int get hashCode => Object.hash(
    name,
    Object.hashAllUnordered(
      props.entries.map((e) => Object.hash(e.key, _valueHash(e.value))),
    ),
  );

  @override
  String toString() => 'AnalyticsEvent($name, $props)';
}

enum OnboardingStepName {
  welcome,
  quitDay,
  reason,
  habit,
  why,
  reminder,
  wall,
  promise,
}

enum RescueActionKind { checkIn, pickBackUp, reset }

enum ReplaySource { notification, home, weekly, list }

enum ShareKind { day14, test }

enum PurchaseResult { success, cancelled, error }

enum SettingName { homeStyle, checkInMode, reminderTime, shareUsage }

AnalyticsEvent onboardingStep(
  OnboardingStepName step, {
  required bool shortFlow,
}) => AnalyticsEvent('onboarding_step', {
  'step': step.name,
  'short_flow': shortFlow,
});

AnalyticsEvent habitCreated({
  String? templateId,
  QuitDayAnswer? quizQuitDay,
  QuitReason? quizReason,
  required int reminderMinutes,
  required bool shortFlow,
}) => AnalyticsEvent('habit_created', {
  'template': isKnownTemplateId(templateId) ? templateId! : 'custom',
  if (quizQuitDay != null) 'quiz_quit_day': quizQuitDay.name,
  if (quizReason != null) 'quiz_reason': quizReason.name,
  'reminder_hour': reminderMinutes ~/ 60,
  'short_flow': shortFlow,
});

AnalyticsEvent notificationPermission({required bool granted}) =>
    AnalyticsEvent('notification_permission', {'granted': granted});

AnalyticsEvent checkedIn({required int day, required int attempt}) =>
    AnalyticsEvent('checked_in', {'day': day, 'attempt': attempt});

AnalyticsEvent quitDayLearned(int quitDay) =>
    AnalyticsEvent('quit_day_learned', {'quit_day': quitDay});

AnalyticsEvent wallPassed(int quitDay) =>
    AnalyticsEvent('wall_passed', {'quit_day': quitDay});

AnalyticsEvent dayFourteenReached(int attempt) =>
    AnalyticsEvent('day_14_reached', {'attempt': attempt});

AnalyticsEvent rescueShown(
  RescueReason reason, {
  required int day,
  required int attempt,
}) => AnalyticsEvent('rescue_shown', {
  'reason': reason.name,
  'day': day,
  'attempt': attempt,
});

AnalyticsEvent rescueAction(RescueActionKind action, {required int day}) =>
    AnalyticsEvent('rescue_action', {'action': action.name, 'day': day});

AnalyticsEvent freshStart({required bool keepClips, required int dayReached}) =>
    AnalyticsEvent('fresh_start', {
      'keep_clips': keepClips,
      'day_reached': dayReached,
    });

AnalyticsEvent clipRecorded(ClipType type, {required int durationMs}) =>
    AnalyticsEvent('clip_recorded', {
      'type': type.name,
      'duration_s': (durationMs / 1000).round(),
    });

AnalyticsEvent replayPlayed(ReplaySource source) =>
    AnalyticsEvent('replay_played', {'source': source.name});

AnalyticsEvent timerUsed({required bool completed}) =>
    AnalyticsEvent('timer_used', {'completed': completed});

AnalyticsEvent shareCardShared(ShareKind kind) =>
    AnalyticsEvent('share_card_shared', {'kind': kind.name});

AnalyticsEvent paywallViewed(Feature? from) =>
    AnalyticsEvent('paywall_viewed', {'from': from?.name ?? 'settings'});

AnalyticsEvent purchase(ProPlan plan, PurchaseResult result) =>
    AnalyticsEvent('purchase', {'plan': plan.name, 'result': result.name});

AnalyticsEvent settingChanged(SettingName setting, Object value) {
  final Object encoded;
  if (value is Enum) {
    encoded = value.name;
  } else if (value is bool || value is int) {
    encoded = value;
  } else {
    throw ArgumentError.value(
      value,
      'value',
      'Setting values must be an Enum, bool, or int.',
    );
  }
  return AnalyticsEvent('setting_changed', {
    'setting': setting.name,
    'value': encoded,
  });
}

final Set<String> _knownTemplateIds = {for (final t in habitTemplates) t.id};

/// True only when [id] matches one of the built-in templates in [habitTemplates].
bool isKnownTemplateId(String? id) =>
    id != null && _knownTemplateIds.contains(id);

final Set<String> _allowedStrings = {
  for (final e in OnboardingStepName.values) e.name,
  for (final e in RescueActionKind.values) e.name,
  for (final e in ReplaySource.values) e.name,
  for (final e in ShareKind.values) e.name,
  for (final e in PurchaseResult.values) e.name,
  for (final e in SettingName.values) e.name,
  for (final e in QuitDayAnswer.values) e.name,
  for (final e in QuitReason.values) e.name,
  for (final e in RescueReason.values) e.name,
  for (final e in ClipType.values) e.name,
  for (final e in Feature.values) e.name,
  for (final e in ProPlan.values) e.name,
  for (final e in HomeStyle.values) e.name,
  for (final e in CheckInMode.values) e.name,
  ..._knownTemplateIds,
  'custom',
  'settings',
};

/// True only when every value in [props] is an `int`, `bool`, `List<String>`,
/// or an allowlisted enum/template/fixed string.
bool propsAreSafe(Map<String, Object> props) {
  for (final value in props.values) {
    if (value is int || value is bool || value is List<String>) continue;
    if (value is String && _allowedStrings.contains(value)) continue;
    return false;
  }
  return true;
}

bool _propsEqual(Map<String, Object> a, Map<String, Object> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key)) return false;
    if (!_valueEquals(entry.value, b[entry.key]!)) return false;
  }
  return true;
}

bool _valueEquals(Object a, Object b) {
  if (identical(a, b)) return true;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
  return a == b;
}

int _valueHash(Object value) =>
    value is List ? Object.hashAll(value) : value.hashCode;
