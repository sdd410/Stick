import 'dart:convert';

import 'package:home_widget/home_widget.dart';

import '../domain/day_clock.dart';
import '../domain/models.dart';

/// One habit as the home-screen widget shows it.
class WidgetHabit {
  const WidgetHabit({
    required this.id,
    required this.emoji,
    required this.name,
    required this.label,
    required this.doneDay,
  });

  final int id;
  final String emoji;
  final String name;

  /// "Day N", as Home shows it.
  final String label;

  /// Today's day key when checked in today, else null. The widget compares
  /// it with its own today, so the lime clears after 3 am without the app.
  final DayKey? doneDay;

  Map<String, Object?> toJson() => {
    'id': id,
    'emoji': emoji,
    'name': name,
    'label': label,
    'doneDay': doneDay,
  };
}

/// Everything the widget needs, saved as JSON under the `stick` key.
class WidgetPayload {
  const WidgetPayload({required this.pro, required this.habits});

  /// False shows "Stick Pro: tap to unlock".
  final bool pro;

  /// Live, usable habits in order (archived and read-only ones left out).
  final List<WidgetHabit> habits;

  String encode() => jsonEncode({
    'pro': pro,
    'habits': [for (final h in habits) h.toJson()],
  });
}

WidgetPayload widgetPayloadFor({
  required List<Habit> habits,
  required Map<int, HomeState> homes,
  required Set<int> usable,
  required bool pro,
  required DayKey today,
}) {
  return WidgetPayload(
    pro: pro,
    habits: [
      for (final h in habits)
        if (!h.archived && usable.contains(h.id) && homes[h.id] != null)
          WidgetHabit(
            id: h.id,
            emoji: h.emoji,
            name: h.name,
            label: 'Day ${homes[h.id]!.dayNumber}',
            doneDay: homes[h.id]!.checkedInToday ? today : null,
          ),
    ],
  );
}

/// Where the controller sends the widget payload.
abstract class WidgetSink {
  Future<void> push(WidgetPayload p);
}

class NoopWidgetSink implements WidgetSink {
  const NoopWidgetSink();

  @override
  Future<void> push(WidgetPayload p) async {}
}

/// Android home-screen widget via the home_widget plugin (local prefs only).
class HomeWidgetSink implements WidgetSink {
  const HomeWidgetSink();

  static const dataKey = 'stick';
  static const androidName = 'StickWidgetProvider';

  @override
  Future<void> push(WidgetPayload p) async {
    await HomeWidget.saveWidgetData<String>(dataKey, p.encode());
    await HomeWidget.updateWidget(androidName: androidName);
  }
}

/// True when a widget tap URI asks for the Pro screen (`stick://pro`).
bool isProWidgetUri(Uri? uri) =>
    uri != null && uri.scheme == 'stick' && uri.host == 'pro';
