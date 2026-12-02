import 'package:flutter_test/flutter_test.dart';
import 'package:stick/domain/analytics_events.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/domain/models.dart';
import 'package:stick/domain/onboarding.dart';
import 'package:stick/domain/tiers.dart';

void main() {
  group('habitCreated', () {
    test('maps unknown or null templateId to custom and keeps known ids', () {
      final secret = habitCreated(
        templateId: 'my secret habit',
        reminderMinutes: 480,
        shortFlow: false,
      );
      expect(secret.name, 'habit_created');
      expect(secret.props['template'], 'custom');

      final blank = habitCreated(reminderMinutes: 480, shortFlow: false);
      expect(blank.props['template'], 'custom');

      final known = habitCreated(
        templateId: 'walk',
        reminderMinutes: 480,
        shortFlow: false,
      );
      expect(known.props['template'], 'walk');
    });

    test('computes reminder_hour and omits null quiz answers', () {
      final event = habitCreated(reminderMinutes: 7 * 60 + 30, shortFlow: true);
      expect(event.props['reminder_hour'], 7);
      expect(event.props['short_flow'], true);
      expect(event.props.containsKey('quiz_quit_day'), isFalse);
      expect(event.props.containsKey('quiz_reason'), isFalse);

      final withQuiz = habitCreated(
        templateId: 'read',
        quizQuitDay: QuitDayAnswer.day3,
        quizReason: QuitReason.busy,
        reminderMinutes: 480,
        shortFlow: false,
      );
      expect(withQuiz.props['quiz_quit_day'], 'day3');
      expect(withQuiz.props['quiz_reason'], 'busy');
    });
  });

  test('clipRecorded rounds durationMs to seconds', () {
    expect(
      clipRecorded(ClipType.voice, durationMs: 4600),
      const AnalyticsEvent('clip_recorded', {'type': 'voice', 'duration_s': 5}),
    );
    expect(
      clipRecorded(ClipType.video, durationMs: 4400),
      const AnalyticsEvent('clip_recorded', {'type': 'video', 'duration_s': 4}),
    );
  });

  test('rescueShown formats reason and counts', () {
    final event = rescueShown(RescueReason.afterMiss, day: 4, attempt: 2);
    expect(event.name, 'rescue_shown');
    expect(event.props, {'reason': 'afterMiss', 'day': 4, 'attempt': 2});
  });

  test('paywallViewed uses settings fallback when from is null', () {
    expect(
      paywallViewed(null),
      const AnalyticsEvent('paywall_viewed', {'from': 'settings'}),
    );
    expect(
      paywallViewed(Feature.homeWidget),
      const AnalyticsEvent('paywall_viewed', {'from': 'homeWidget'}),
    );
  });

  group('settingChanged', () {
    test('throws ArgumentError on raw string or unsupported value', () {
      expect(
        () => settingChanged(SettingName.homeStyle, 'some text'),
        throwsArgumentError,
      );
      expect(
        () => settingChanged(SettingName.reminderTime, 12.5),
        throwsArgumentError,
      );
    });

    test('accepts Enum, bool, and int values', () {
      expect(
        settingChanged(SettingName.homeStyle, HomeStyle.road),
        const AnalyticsEvent('setting_changed', {
          'setting': 'homeStyle',
          'value': 'road',
        }),
      );
      expect(
        settingChanged(SettingName.shareUsage, false),
        const AnalyticsEvent('setting_changed', {
          'setting': 'shareUsage',
          'value': false,
        }),
      );
      expect(
        settingChanged(SettingName.reminderTime, 480),
        const AnalyticsEvent('setting_changed', {
          'setting': 'reminderTime',
          'value': 480,
        }),
      );
    });
  });

  test(
    'every builder produces exact event shape, safe props, and snake_case name',
    () {
      final samples = <AnalyticsEvent>[
        onboardingStep(OnboardingStepName.welcome, shortFlow: false),
        habitCreated(
          templateId: 'walk',
          quizQuitDay: QuitDayAnswer.day3,
          quizReason: QuitReason.tired,
          reminderMinutes: 480,
          shortFlow: false,
        ),
        notificationPermission(granted: true),
        checkedIn(day: 1, attempt: 1),
        quitDayLearned(3),
        wallPassed(3),
        dayFourteenReached(1),
        rescueShown(RescueReason.quitDay, day: 3, attempt: 1),
        rescueAction(RescueActionKind.pickBackUp, day: 4),
        freshStart(keepClips: true, dayReached: 5),
        clipRecorded(ClipType.voice, durationMs: 4600),
        replayPlayed(ReplaySource.home),
        timerUsed(completed: true),
        shareCardShared(ShareKind.day14),
        paywallViewed(Feature.history),
        purchase(ProPlan.yearly, PurchaseResult.success),
        settingChanged(SettingName.checkInMode, CheckInMode.tap),
      ];

      expect(samples, const [
        AnalyticsEvent('onboarding_step', {
          'step': 'welcome',
          'short_flow': false,
        }),
        AnalyticsEvent('habit_created', {
          'template': 'walk',
          'quiz_quit_day': 'day3',
          'quiz_reason': 'tired',
          'reminder_hour': 8,
          'short_flow': false,
        }),
        AnalyticsEvent('notification_permission', {'granted': true}),
        AnalyticsEvent('checked_in', {'day': 1, 'attempt': 1}),
        AnalyticsEvent('quit_day_learned', {'quit_day': 3}),
        AnalyticsEvent('wall_passed', {'quit_day': 3}),
        AnalyticsEvent('day_14_reached', {'attempt': 1}),
        AnalyticsEvent('rescue_shown', {
          'reason': 'quitDay',
          'day': 3,
          'attempt': 1,
        }),
        AnalyticsEvent('rescue_action', {'action': 'pickBackUp', 'day': 4}),
        AnalyticsEvent('fresh_start', {'keep_clips': true, 'day_reached': 5}),
        AnalyticsEvent('clip_recorded', {'type': 'voice', 'duration_s': 5}),
        AnalyticsEvent('replay_played', {'source': 'home'}),
        AnalyticsEvent('timer_used', {'completed': true}),
        AnalyticsEvent('share_card_shared', {'kind': 'day14'}),
        AnalyticsEvent('paywall_viewed', {'from': 'history'}),
        AnalyticsEvent('purchase', {'plan': 'yearly', 'result': 'success'}),
        AnalyticsEvent('setting_changed', {
          'setting': 'checkInMode',
          'value': 'tap',
        }),
      ]);

      final namePattern = RegExp(r'^[a-z0-9_]+$');
      for (final e in samples) {
        expect(namePattern.hasMatch(e.name), isTrue, reason: e.name);
        expect(propsAreSafe(e.props), isTrue, reason: '${e.name}: ${e.props}');
      }
    },
  );

  test('propsAreSafe rejects freeform strings and accepts safe values', () {
    expect(propsAreSafe({'x': 'Go to the gym'}), isFalse);
    expect(propsAreSafe({'x': 'walk'}), isTrue);
    expect(propsAreSafe({'x': 'custom'}), isTrue);
    expect(propsAreSafe({'x': 'settings'}), isTrue);
    expect(propsAreSafe({'x': OnboardingStepName.promise.name}), isTrue);
    expect(propsAreSafe({'x': 42, 'y': true}), isTrue);
    expect(
      propsAreSafe({
        'widget_kinds': <String>['compact', 'big'],
      }),
      isTrue,
    );
    expect(propsAreSafe({'x': 3.14}), isFalse);
  });

  test('isKnownTemplateId checks habitTemplates', () {
    for (final t in habitTemplates) {
      expect(isKnownTemplateId(t.id), isTrue, reason: t.id);
    }
    expect(isKnownTemplateId(null), isFalse);
    expect(isKnownTemplateId(''), isFalse);
    expect(isKnownTemplateId('my secret habit'), isFalse);
    expect(isKnownTemplateId('Walk'), isFalse);
  });

  test('AnalyticsEvent equality, hashCode, and toString', () {
    const a = AnalyticsEvent('checked_in', {'day': 1, 'attempt': 2});
    final b = checkedIn(day: 1, attempt: 2);
    const c = AnalyticsEvent('checked_in', {'day': 2, 'attempt': 2});
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(c));
    expect(a.toString(), contains('checked_in'));
  });
}
