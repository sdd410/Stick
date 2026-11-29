import 'package:flutter_test/flutter_test.dart';
import 'package:stick/domain/entitlement.dart';

void main() {
  final now = DateTime(2026, 12, 1, 12);
  Entitlement eff(Entitlement e, {bool allPro = false}) =>
      effectiveEntitlement(stored: e, now: now, allPro: allPro);

  test(
    'lifetime wins over a subscription',
    () => expect(
      fromOwned(
        const OwnedPurchases(lifetime: true, subscription: ProPlan.monthly),
        now,
      ).source,
      ProSource.lifetime,
    ),
  );
  test(
    'yearly wins over monthly is not possible; a subscription maps to its plan',
    () {
      expect(
        fromOwned(
          const OwnedPurchases(subscription: ProPlan.yearly),
          now,
        ).source,
        ProSource.yearly,
      );
      expect(
        fromOwned(
          const OwnedPurchases(subscription: ProPlan.monthly),
          now,
        ).source,
        ProSource.monthly,
      );
    },
  );
  test('nothing owned is a successful check that says free', () {
    final e = fromOwned(const OwnedPurchases(), now);
    expect(e.isPro, isFalse);
    expect(e.checkedAt, now);
  });
  test(
    'a subscriber checked 6 days ago keeps Pro offline',
    () => expect(
      eff(
        Entitlement(
          source: ProSource.yearly,
          checkedAt: now.subtract(const Duration(days: 6)),
        ),
      ).isPro,
      isTrue,
    ),
  );
  test(
    'a subscriber checked 8 days ago is free until Play answers',
    () => expect(
      eff(
        Entitlement(
          source: ProSource.monthly,
          checkedAt: now.subtract(const Duration(days: 8)),
        ),
      ).isPro,
      isFalse,
    ),
  );
  test(
    'a subscriber with no check time is free',
    () => expect(
      eff(const Entitlement(source: ProSource.monthly)).isPro,
      isFalse,
    ),
  );
  test(
    'lifetime never expires offline',
    () => expect(
      eff(
        Entitlement(
          source: ProSource.lifetime,
          checkedAt: now.subtract(const Duration(days: 400)),
        ),
      ).source,
      ProSource.lifetime,
    ),
  );
  test(
    'ALL_PRO makes everyone a tester',
    () => expect(eff(Entitlement.free, allPro: true).source, ProSource.tester),
  );
  test(
    'a subscriber whose check time is in the future (clock set back '
    'after a check, or set ahead to keep Pro) is free until Play answers',
    () {
      final ahead = Entitlement(
        source: ProSource.yearly,
        checkedAt: now.add(const Duration(days: 2)),
      );
      expect(eff(ahead).isPro, isFalse);
      expect(eff(ahead).checkedAt, ahead.checkedAt);
    },
  );
  test('lifetime with a future check time stays lifetime', () {
    expect(
      eff(
        Entitlement(
          source: ProSource.lifetime,
          checkedAt: now.add(const Duration(days: 2)),
        ),
      ).source,
      ProSource.lifetime,
    );
  });
}
