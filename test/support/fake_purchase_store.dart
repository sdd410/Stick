import 'dart:async';

import 'package:stick/domain/entitlement.dart';
import 'package:stick/services/purchase_store.dart';

/// The three Play offers as Play would localise them in India.
const fakeOffers = [
  ProOffer(
    plan: ProPlan.yearly,
    price: '₹299.00',
    trialDays: 7,
    monthlyEquivalent: '₹25',
  ),
  ProOffer(plan: ProPlan.monthly, price: '₹49.00'),
  ProOffer(plan: ProPlan.lifetime, price: '₹699.00'),
];

/// A scripted Play store: never touches the real billing plugin.
class FakePurchaseStore implements PurchaseStore {
  FakePurchaseStore({this.offerList = fakeOffers, this.owned});

  List<ProOffer> offerList;

  /// What the next [queryOwned] returns; null = Play did not answer.
  OwnedPurchases? owned;

  /// What [pendingFound] reports after a successful [queryOwned].
  @override
  bool pendingFound = false;

  final bought = <ProPlan>[];
  int queries = 0;
  int offerQueries = 0;
  int manageOpened = 0;

  final _updates = StreamController<PurchaseUpdate>.broadcast();

  /// Sends a purchase update as Play's purchase stream would.
  void emit(ProPlan plan, PurchaseOutcome outcome) =>
      _updates.add(PurchaseUpdate(plan, outcome));

  @override
  Future<List<ProOffer>> offers() async {
    offerQueries++;
    return offerList;
  }

  @override
  Future<OwnedPurchases?> queryOwned() async {
    queries++;
    return owned;
  }

  @override
  Future<void> buy(ProPlan plan) async => bought.add(plan);

  @override
  Stream<PurchaseUpdate> get updates => _updates.stream;

  @override
  Future<void> openManageSubscriptions() async => manageOpened++;
}
