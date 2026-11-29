import 'entitlement.dart';

enum Feature { multipleHabits, homeWidget, history }

enum Tier { free, pro }

/// Moving a feature between free and Pro is a one-line change here.
const Map<Feature, Tier> tiers = {
  Feature.multipleHabits: Tier.pro,
  Feature.homeWidget: Tier.pro,
  Feature.history: Tier.pro,
};

bool canUse(Feature f, Entitlement e) =>
    (tiers[f] ?? Tier.pro) == Tier.free || e.isPro;
