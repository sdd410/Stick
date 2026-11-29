import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../domain/entitlement.dart';
import 'contact.dart';

/// Play product ids (section 1 of the Pro design).
const subscriptionProductId = 'stick_pro';
const lifetimeProductId = 'stick_pro_lifetime';
const monthlyBasePlan = 'monthly';
const yearlyBasePlan = 'yearly';
const yearlyTrialOffer = 'yearly-free-trial';

final manageSubscriptionsUrl = Uri.parse(
  'https://play.google.com/store/account/subscriptions'
  '?package=com.th3on3guy.stick',
);

/// One plan as Play sells it, with Play's localised price.
class ProOffer {
  const ProOffer({
    required this.plan,
    required this.price,
    this.trialDays,
    this.monthlyEquivalent,
  });

  final ProPlan plan;

  /// Play's formatted price, shown verbatim.
  final String price;

  /// Free days before the first charge, when Play offers a trial.
  final int? trialDays;

  /// The yearly price divided by 12, in the same currency (yearly only).
  final String? monthlyEquivalent;
}

enum PurchaseOutcome { purchased, pending, canceled, error }

class PurchaseUpdate {
  const PurchaseUpdate(this.plan, this.outcome);
  final ProPlan plan;
  final PurchaseOutcome outcome;
}

/// Google Play behind an interface, so tests never touch the plugin.
abstract class PurchaseStore {
  /// Empty when Play is unavailable.
  Future<List<ProOffer>> offers();

  /// Null when Play did not answer: never treat that as "owns nothing".
  Future<OwnedPurchases?> queryOwned();

  /// Whether the last successful [queryOwned] saw a pending Pro purchase.
  /// Play drops a failed pending payment without any update, so this is how
  /// a stale "pending" gets cleared.
  bool get pendingFound;

  /// Starts Play's purchase flow. Monthly to yearly uses Play's
  /// subscription replacement.
  Future<void> buy(ProPlan plan);

  /// Purchase results. The store acknowledges purchases itself.
  Stream<PurchaseUpdate> get updates;

  Future<void> openManageSubscriptions();
}

/// [yearlyPrice] (Play's formatted text) divided by 12, keeping its currency
/// symbol, its position and its decimal mark. Whole units from 10 up.
String monthlyEquivalent(String yearlyPrice, double yearlyRaw) {
  final number = RegExp(r'\d(?:[\d.,\s ]*\d)?').firstMatch(yearlyPrice);
  final perMonth = yearlyRaw / 12;
  final text = perMonth >= 10
      ? perMonth.round().toString()
      : perMonth.toStringAsFixed(2);
  if (number == null) return text;
  // A comma followed by exactly two digits at the end is a decimal comma.
  final commaDecimal = RegExp(r',\d{2}$').hasMatch(number.group(0)!);
  final shown = commaDecimal ? text.replaceAll('.', ',') : text;
  return yearlyPrice.replaceRange(number.start, number.end, shown);
}

/// Days in an ISO 8601 period like P7D, P1W or P1M (30 days).
int? periodDays(String iso) {
  final m = RegExp(r'^P(?:(\d+)M)?(?:(\d+)W)?(?:(\d+)D)?$').firstMatch(iso);
  if (m == null) return null;
  int g(int i) => int.tryParse(m.group(i) ?? '') ?? 0;
  final days = g(1) * 30 + g(2) * 7 + g(3);
  return days == 0 ? null : days;
}

/// The real store, through the official in_app_purchase plugin. Kept thin:
/// the rules live in ProService.
class PlayPurchaseStore implements PurchaseStore {
  PlayPurchaseStore({
    InAppPurchase? iap,
    this.subscriptionPlanHint,
    this.timeout = const Duration(seconds: 10),
  }) : _iap = iap ?? InAppPurchase.instance {
    // Listen from the start so no purchase update is missed.
    _sub = _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) => debugPrint('purchase stream error: $e'),
    );
  }

  final InAppPurchase _iap;
  final Duration timeout;

  /// Play does not say which base plan an owned subscription is on; this
  /// returns the plan last stored (ProService passes the controller's).
  final ProPlan? Function()? subscriptionPlanHint;

  late final StreamSubscription<List<PurchaseDetails>> _sub;
  final _updates = StreamController<PurchaseUpdate>.broadcast();

  // Product details from the last offers() call, needed to buy.
  final Map<ProPlan, GooglePlayProductDetails> _details = {};
  GooglePlayProductDetails? _yearlyTrial;

  // The owned subscription from the last query (for monthly -> yearly).
  GooglePlayPurchaseDetails? _ownedSubscription;
  ProPlan? _buying;
  ProPlan? _ownedPlan;
  bool _pendingFound = false;

  @override
  bool get pendingFound => _pendingFound;

  @override
  Stream<PurchaseUpdate> get updates => _updates.stream;

  void dispose() {
    _sub.cancel();
    _updates.close();
  }

  ProPlan _subscriptionPlan() =>
      _buying == ProPlan.monthly || _buying == ProPlan.yearly
      ? _buying!
      : _ownedPlan ?? subscriptionPlanHint?.call() ?? ProPlan.monthly;

  ProPlan? _planOf(PurchaseDetails p) => switch (p.productID) {
    lifetimeProductId => ProPlan.lifetime,
    subscriptionProductId => _subscriptionPlan(),
    _ => null,
  };

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      final plan = _planOf(p);
      if (plan == null) continue;
      final outcome = switch (p.status) {
        PurchaseStatus.pending => PurchaseOutcome.pending,
        PurchaseStatus.purchased ||
        PurchaseStatus.restored => PurchaseOutcome.purchased,
        PurchaseStatus.canceled => PurchaseOutcome.canceled,
        PurchaseStatus.error => PurchaseOutcome.error,
      };
      if (outcome == PurchaseOutcome.purchased && plan != ProPlan.lifetime) {
        _ownedPlan = plan;
      }
      if (p.pendingCompletePurchase && outcome != PurchaseOutcome.pending) {
        try {
          await _iap.completePurchase(p);
        } catch (e) {
          debugPrint('completePurchase failed: $e');
        }
      }
      if (outcome != PurchaseOutcome.pending) _buying = null;
      _updates.add(PurchaseUpdate(plan, outcome));
    }
  }

  @override
  Future<List<ProOffer>> offers() async {
    try {
      if (!await _iap.isAvailable().timeout(timeout)) return const [];
      final r = await _iap
          .queryProductDetails({subscriptionProductId, lifetimeProductId})
          .timeout(timeout);
      if (r.error != null) return const [];
      _details.clear();
      _yearlyTrial = null;
      for (final d in r.productDetails.whereType<GooglePlayProductDetails>()) {
        if (d.id == lifetimeProductId) {
          _details[ProPlan.lifetime] = d;
          continue;
        }
        final i = d.subscriptionIndex;
        final o = i == null
            ? null
            : d.productDetails.subscriptionOfferDetails?[i];
        if (o == null) continue;
        final plan = switch (o.basePlanId) {
          monthlyBasePlan => ProPlan.monthly,
          yearlyBasePlan => ProPlan.yearly,
          _ => null,
        };
        if (plan == null) continue;
        if (o.offerId == null) {
          _details[plan] = d;
        } else if (plan == ProPlan.yearly && o.offerId == yearlyTrialOffer) {
          // Play only lists the trial offer to people who can still use it.
          _yearlyTrial = d;
        }
      }
      return [
        for (final plan in ProPlan.values)
          if (_details[plan] case final d?) _offer(plan, d),
      ];
    } catch (e) {
      debugPrint('offers failed: $e');
      return const [];
    }
  }

  ProOffer _offer(ProPlan plan, GooglePlayProductDetails d) {
    if (plan != ProPlan.yearly) return ProOffer(plan: plan, price: d.price);
    int? trial;
    final t = _yearlyTrial;
    if (t != null) {
      final phases = t
          .productDetails
          .subscriptionOfferDetails![t.subscriptionIndex!]
          .pricingPhases;
      final free = phases.where((p) => p.priceAmountMicros == 0);
      if (free.isNotEmpty) trial = periodDays(free.first.billingPeriod);
    }
    return ProOffer(
      plan: plan,
      price: d.price,
      trialDays: trial,
      monthlyEquivalent: monthlyEquivalent(d.price, d.rawPrice),
    );
  }

  @override
  Future<OwnedPurchases?> queryOwned() async {
    try {
      if (!await _iap.isAvailable().timeout(timeout)) return null;
      final android = _iap
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final r = await android.queryPastPurchases().timeout(timeout);
      if (r.error != null) return null;
      var lifetime = false;
      var pending = false;
      GooglePlayPurchaseDetails? sub;
      for (final p in r.pastPurchases) {
        final state = p.billingClientPurchase.purchaseState;
        // Pending purchases never unlock.
        if (state != PurchaseStateWrapper.purchased) {
          if (state == PurchaseStateWrapper.pending &&
              (p.productID == subscriptionProductId ||
                  p.productID == lifetimeProductId)) {
            pending = true;
          }
          continue;
        }
        if (p.pendingCompletePurchase) {
          try {
            await _iap.completePurchase(p);
          } catch (e) {
            debugPrint('completePurchase failed: $e');
          }
        }
        if (p.productID == lifetimeProductId) lifetime = true;
        if (p.productID == subscriptionProductId) sub = p;
      }
      _ownedSubscription = sub;
      _pendingFound = pending;
      if (sub == null) _ownedPlan = null;
      return OwnedPurchases(
        lifetime: lifetime,
        subscription: sub == null ? null : _subscriptionPlan(),
      );
    } catch (e) {
      debugPrint('queryOwned failed: $e');
      return null;
    }
  }

  @override
  Future<void> buy(ProPlan plan) async {
    if (_details.isEmpty) await offers();
    final d = plan == ProPlan.yearly
        ? (_yearlyTrial ?? _details[plan])
        : _details[plan];
    if (d == null) {
      _updates.add(PurchaseUpdate(plan, PurchaseOutcome.error));
      return;
    }
    _buying = plan;
    final old = _ownedSubscription;
    final param = GooglePlayPurchaseParam(
      productDetails: d,
      offerToken: d.offerToken,
      changeSubscriptionParam: plan == ProPlan.yearly && old != null
          ? ChangeSubscriptionParam(
              oldPurchaseDetails: old,
              // Play's default replacement: time-prorated upgrade.
              replacementMode: ReplacementMode.withTimeProration,
            )
          : null,
    );
    try {
      // Subscriptions and lifetime are both bought as non-consumables.
      final started = await _iap.buyNonConsumable(purchaseParam: param);
      if (!started) {
        _buying = null;
        _updates.add(PurchaseUpdate(plan, PurchaseOutcome.error));
      }
    } catch (e) {
      debugPrint('buy failed: $e');
      _buying = null;
      _updates.add(PurchaseUpdate(plan, PurchaseOutcome.error));
    }
  }

  @override
  Future<void> openManageSubscriptions() async {
    await openExternalLink(manageSubscriptionsUrl);
  }
}
