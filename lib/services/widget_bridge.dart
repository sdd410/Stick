import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../domain/daily_lines.dart';
import '../domain/day_clock.dart';
import '../domain/models.dart';

/// One habit as the home-screen widget shows it.
class WidgetHabit {
  const WidgetHabit({
    required this.id,
    required this.emoji,
    required this.name,
    required this.label,
    required this.day,
    required this.next,
    required this.doneDay,
    this.checkIns = const [],
  });

  final int id;
  final String emoji;
  final String name;

  /// "Day N", as Home shows it.
  final String label;

  /// N from [label], for the big-number and ring designs.
  final int day;

  /// The next milestone above [day] (see [nextMilestone]), for the ring.
  final int next;

  /// Today's day key when checked in today, else null. The widget compares
  /// it with its own today, so the lime clears after 3 am without the app.
  final DayKey? doneDay;

  /// The current attempt's check-in days in the last 7 days, oldest first,
  /// for the week design (the widget works out this week and today itself).
  final List<DayKey> checkIns;

  Map<String, Object?> toJson() => {
    'id': id,
    'emoji': emoji,
    'name': name,
    'label': label,
    'day': day,
    'next': next,
    'doneDay': doneDay,
    'checkIns': checkIns,
  };
}

/// Everything the widget needs, saved as JSON under the `stick` key.
class WidgetPayload {
  const WidgetPayload({
    required this.pro,
    required this.habits,
    this.lines = const {},
  });

  /// False shows "Stick Pro: tap to unlock".
  final bool pro;

  /// Live, usable habits in order (archived and read-only ones left out).
  final List<WidgetHabit> habits;

  /// The daily line (as in the reminder) for today-1 to today+7, keyed by
  /// day, so the large card picks its own today after 3 am without the app.
  final Map<DayKey, String> lines;

  String encode() => jsonEncode({
    'pro': pro,
    'habits': [for (final h in habits) h.toJson()],
    'lines': lines,
  });
}

/// The ring's target: 7, 14, 21, 30, 60, 100, then every +100, always
/// above [day].
int nextMilestone(int day) {
  const steps = [7, 14, 21, 30, 60, 100];
  for (final m in steps) {
    if (m > day) return m;
  }
  return (day ~/ 100 + 1) * 100;
}

/// [checkIns] holds each habit's current-attempt check-in days.
WidgetPayload widgetPayloadFor({
  required List<Habit> habits,
  required Map<int, HomeState> homes,
  required Set<int> usable,
  required bool pro,
  required DayKey today,
  Map<int, List<DayKey>> checkIns = const {},
}) {
  final from = addDays(today, -6);
  List<DayKey> recent(int id) {
    final days = {
      for (final d in checkIns[id] ?? const <DayKey>[])
        if (d.compareTo(from) >= 0 && d.compareTo(today) <= 0) d,
    }.toList()..sort();
    return days;
  }

  return WidgetPayload(
    pro: pro,
    lines: {
      for (var i = -1; i <= 7; i++)
        addDays(today, i): dailyLineFor(addDays(today, i)),
    },
    habits: [
      for (final h in habits)
        if (!h.archived && usable.contains(h.id) && homes[h.id] != null)
          WidgetHabit(
            id: h.id,
            emoji: h.emoji,
            name: h.name,
            label: 'Day ${homes[h.id]!.dayNumber}',
            day: homes[h.id]!.dayNumber,
            next: nextMilestone(homes[h.id]!.dayNumber),
            doneDay: homes[h.id]!.checkedInToday ? today : null,
            checkIns: recent(h.id),
          ),
    ],
  );
}

/// Where the controller sends the widget payload.
abstract class WidgetSink {
  Future<void> push(WidgetPayload p);
  Future<List<String>> installedKinds();
}

class NoopWidgetSink implements WidgetSink {
  const NoopWidgetSink();

  @override
  Future<void> push(WidgetPayload p) async {}

  @override
  Future<List<String>> installedKinds() async => const [];
}

/// Android home-screen widget via the home_widget plugin (local prefs only).
class HomeWidgetSink implements WidgetSink {
  const HomeWidgetSink();

  static const dataKey = 'stick';

  /// One provider per design (A compact, B big number, C week, D ring,
  /// E card). A keeps the original class so placed widgets keep working.
  static const androidNames = [
    'StickWidgetProvider',
    'StickBigWidgetProvider',
    'StickWeekWidgetProvider',
    'StickRingWidgetProvider',
    'StickCardWidgetProvider',
  ];

  static const kindByProvider = {
    'StickWidgetProvider': 'compact',
    'StickBigWidgetProvider': 'big',
    'StickWeekWidgetProvider': 'week',
    'StickRingWidgetProvider': 'milestone',
    'StickCardWidgetProvider': 'card',
  };

  /// Maps an Android `AppWidgetProvider` class name to its analytics widget
  /// kind, or null when unknown.
  @visibleForTesting
  static String? kindForClassName(String? name) {
    if (name == null || name.isEmpty) return null;
    return kindByProvider[name.split('.').last];
  }

  @override
  Future<void> push(WidgetPayload p) async {
    await HomeWidget.saveWidgetData<String>(dataKey, p.encode());
    for (final name in androidNames) {
      await HomeWidget.updateWidget(androidName: name);
    }
  }

  @override
  Future<List<String>> installedKinds() async {
    try {
      final widgets = await HomeWidget.getInstalledWidgets();
      return {for (final w in widgets) ?kindForClassName(w.androidClassName)}
          .toList()
        ..sort();
    } catch (e) {
      debugPrint('Widget installedKinds failed: $e');
      return const [];
    }
  }
}

/// True when a widget tap URI asks for the Pro screen (`stick://pro`).
bool isProWidgetUri(Uri? uri) =>
    uri != null && uri.scheme == 'stick' && uri.host == 'pro';

/// True when a widget tap asks for Home (`stick://home`, the card design).
bool isHomeWidgetUri(Uri? uri) =>
    uri != null && uri.scheme == 'stick' && uri.host == 'home';

/// The habit a `stick://home?habit=N` tap wants on Home, else null.
int? homeHabitOf(Uri? uri) => isHomeWidgetUri(uri)
    ? int.tryParse(uri!.queryParameters['habit'] ?? '')
    : null;
