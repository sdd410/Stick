import 'dart:async';

import 'package:flutter/foundation.dart';

import '../controller/stick_controller.dart';
import '../domain/analytics_events.dart';
import '../domain/entitlement.dart';
import 'purchase_store.dart';

enum RestoreResult { restored, nothingToRestore, unavailable }

/// Buys and checks Pro. A Play query that did not answer never removes Pro:
/// only a completed query reaches [StickController.recordOwned].
class ProService extends ChangeNotifier {
  ProService({
    required PurchaseStore store,
    required StickController controller,
  }) : _store = store,
       _controller = controller {
    _sub = store.updates.listen(_onUpdate);
  }

  final PurchaseStore _store;
  final StickController _controller;
  late final StreamSubscription<PurchaseUpdate> _sub;

  List<ProOffer> _offers = const [];
  bool _offersLoaded = false;
  bool _pending = false;
  bool _busy = false;
  bool _lifetimeWhileSubscribed = false;
  bool _buyingLifetimeWhileSubscribed = false;
  PurchaseOutcome? _lastOutcome;

  List<ProOffer> get offers => _offers;

  /// True once [loadOffers] finished (with or without offers).
  bool get offersLoaded => _offersLoaded;

  /// A purchase is waiting for Google (UPI, cash): Pro is not unlocked yet.
  bool get pending => _pending;

  /// Play's purchase flow is being started.
  bool get busy => _busy;

  /// The last purchase result, for the screen's message.
  PurchaseOutcome? get lastOutcome => _lastOutcome;

  /// A subscriber just bought lifetime and should cancel the subscription.
  bool get justBoughtLifetimeWhileSubscribed => _lifetimeWhileSubscribed;

  /// ALL_PRO builds: everything is unlocked and the store is never asked.
  bool get isTester => _controller.entitlement.source == ProSource.tester;

  bool get _subscribed => switch (_controller.entitlement.source) {
    ProSource.monthly || ProSource.yearly => true,
    _ => false,
  };

  Future<void> loadOffers() async {
    if (isTester) {
      _offersLoaded = true;
      notifyListeners();
      return;
    }
    try {
      _offers = await _store.offers();
    } catch (e) {
      debugPrint('offers failed: $e');
      _offers = const [];
    }
    _offersLoaded = true;
    notifyListeners();
  }

  /// Asks Play what the user owns and stores it. Returns null when Play did
  /// not answer (the stored result stays). [justBought] (a plan Play just
  /// reported as purchased) is stored even if the answer does not list it
  /// yet.
  Future<OwnedPurchases?> _check({ProPlan? justBought}) async {
    if (isTester) return null;
    OwnedPurchases? owned;
    try {
      owned = await _store.queryOwned();
    } catch (e) {
      debugPrint('queryOwned failed: $e');
    }
    if (owned == null) return null;
    // Every answered query says whether a payment is still pending: Play
    // drops failed UPI payments silently and confirms others while the app
    // is closed, so the stream alone would leave "pending" stuck.
    final pending = _store.pendingFound;
    if (pending != _pending) {
      _pending = pending;
      notifyListeners();
    }
    await _controller.recordOwned(
      justBought == null ? owned : withPurchase(owned, justBought),
    );
    return owned;
  }

  Future<void> refresh() async {
    await _check();
  }

  /// [refresh], telling the user what Play found.
  Future<RestoreResult> restore() async {
    final owned = await _check();
    if (owned == null) return RestoreResult.unavailable;
    return owned.lifetime || owned.subscription != null
        ? RestoreResult.restored
        : RestoreResult.nothingToRestore;
  }

  Future<void> buy(ProPlan plan) async {
    if (_busy || _pending || isTester) return;
    _busy = true;
    _lastOutcome = null;
    _buyingLifetimeWhileSubscribed = plan == ProPlan.lifetime && _subscribed;
    notifyListeners();
    try {
      await _store.buy(plan);
    } catch (e) {
      debugPrint('buy failed: $e');
      _lastOutcome = PurchaseOutcome.error;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> openManageSubscriptions() => _store.openManageSubscriptions();

  Future<void> _onUpdate(PurchaseUpdate u) async {
    _lastOutcome = u.outcome;
    switch (u.outcome) {
      case PurchaseOutcome.pending:
        _pending = true;
        notifyListeners();
      case PurchaseOutcome.canceled || PurchaseOutcome.error:
        _pending = false;
        _buyingLifetimeWhileSubscribed = false;
        notifyListeners();
        _controller.track(
          purchase(
            u.plan,
            u.outcome == PurchaseOutcome.canceled
                ? PurchaseResult.cancelled
                : PurchaseResult.error,
          ),
        );
      case PurchaseOutcome.purchased:
        _pending = false;
        final note =
            u.plan == ProPlan.lifetime &&
            (_buyingLifetimeWhileSubscribed || _subscribed);
        _buyingLifetimeWhileSubscribed = false;
        notifyListeners();
        await _afterPurchase(u.plan);
        _controller.track(purchase(u.plan, PurchaseResult.success));
        if (note) _lifetimeWhileSubscribed = true;
        notifyListeners();
    }
  }

  /// Play just reported a completed purchase: re-check (recording the
  /// purchase even if the answer does not list it yet), and if the check
  /// does not answer, trust the purchase itself (it is Play's answer too).
  Future<void> _afterPurchase(ProPlan plan) async {
    try {
      final owned = await _check(justBought: plan);
      if (owned != null) return;
      final current = _controller.entitlement.source;
      if (current == ProSource.lifetime) return;
      await _controller.recordOwned(
        plan == ProPlan.lifetime
            ? const OwnedPurchases(lifetime: true)
            : OwnedPurchases(subscription: plan),
      );
    } catch (e) {
      debugPrint('after purchase failed: $e');
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
