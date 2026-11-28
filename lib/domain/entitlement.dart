/// Where a user's Pro comes from (stored in `flags.proSource`).
enum ProSource { monthly, yearly, lifetime, tester }

/// The plans Play sells.
enum ProPlan { monthly, yearly, lifetime }

/// How long a subscriber keeps Pro without a successful Play check.
const proOfflineGrace = Duration(days: 7);

class Entitlement {
  const Entitlement({this.source, this.checkedAt});

  /// Null means free.
  final ProSource? source;

  /// When Play last answered successfully.
  final DateTime? checkedAt;

  bool get isPro => source != null;

  static const free = Entitlement();
}

/// What a successful Play query says the user owns.
class OwnedPurchases {
  const OwnedPurchases({this.lifetime = false, this.subscription});

  final bool lifetime;

  /// monthly or yearly, or null.
  final ProPlan? subscription;
}

/// [owned] plus a [plan] Play just reported as purchased: a fresh purchase
/// can be missing from the query that follows it, or (for a plan switch)
/// show the old plan. Lifetime stays lifetime.
OwnedPurchases withPurchase(OwnedPurchases owned, ProPlan plan) =>
    plan == ProPlan.lifetime
    ? OwnedPurchases(lifetime: true, subscription: owned.subscription)
    : OwnedPurchases(lifetime: owned.lifetime, subscription: plan);

/// Lifetime beats yearly beats monthly. Nothing owned is still a successful
/// check, so it carries [now].
Entitlement fromOwned(OwnedPurchases owned, DateTime now) {
  final ProSource? source = owned.lifetime
      ? ProSource.lifetime
      : switch (owned.subscription) {
          ProPlan.yearly => ProSource.yearly,
          ProPlan.monthly => ProSource.monthly,
          _ => null,
        };
  return Entitlement(source: source, checkedAt: now);
}

/// The stored result with the offline rules applied: subscribers keep Pro for
/// [proOfflineGrace] after the last successful check, lifetime never expires,
/// and an ALL_PRO build is always a tester.
Entitlement effectiveEntitlement({
  required Entitlement stored,
  required DateTime now,
  required bool allPro,
}) {
  if (allPro) {
    return Entitlement(source: ProSource.tester, checkedAt: stored.checkedAt);
  }
  switch (stored.source) {
    case null:
      return stored;
    case ProSource.lifetime || ProSource.tester:
      return stored;
    case ProSource.monthly || ProSource.yearly:
      final at = stored.checkedAt;
      // A check time in the future means the clock moved: it proves
      // nothing, so the subscriber waits for Play like an expired one.
      final d = at == null ? null : now.difference(at);
      if (d != null && !d.isNegative && d <= proOfflineGrace) return stored;
      return Entitlement(checkedAt: stored.checkedAt);
  }
}
