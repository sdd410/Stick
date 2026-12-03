import 'package:flutter/widgets.dart';

import '../services/pro_service.dart';

/// Provides the [ProService] next to StickScope.
class ProScope extends InheritedNotifier<ProService> {
  const ProScope({super.key, required ProService service, required super.child})
    : super(notifier: service);

  static ProService of(BuildContext context) {
    final s = maybeOf(context);
    assert(s != null, 'No ProScope above this context');
    return s!;
  }

  /// Null when no ProScope is above (tests that do not care about Pro).
  static ProService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProScope>()?.notifier;
}
