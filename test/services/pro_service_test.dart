import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/analytics_events.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/services/analytics.dart';
import 'package:stick/services/pro_service.dart';
import 'package:stick/services/purchase_store.dart';

import '../support/fake_analytics.dart';
import '../support/fake_purchase_store.dart';

class NoSink implements ReminderSink {
  @override
  Future<void> reschedule(List<Snapshot> habits, DateTime now) async {}
  @override
  Future<bool> requestPermission() async => true;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late db_.StickDatabase db;
  late StickController c;
  late FakePurchaseStore store;
  late ProService pro;

  StickController controller({
    bool allPro = false,
    Analytics analytics = const NoopAnalytics(),
  }) => StickController(
    repo: StickRepository(db),
    clock: () => DateTime(2026, 11, 28, 12),
    reminders: NoSink(),
    analytics: analytics,
    allPro: allPro,
  );

  setUp(() async {
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    c = controller();
    await c.open();
    store = FakePurchaseStore();
    pro = ProService(store: store, controller: c);
  });
  tearDown(() async {
    pro.dispose();
    await db.close();
  });

  /// Lets the update stream and the follow-up Play query run.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  test('refresh with owned yearly makes the controller Pro', () async {
    store.owned = const OwnedPurchases(subscription: ProPlan.yearly);
    await pro.refresh();
    expect(c.entitlement.source, ProSource.yearly);
  });

  test('refresh when Play does not answer keeps stored Pro', () async {
    await c.recordOwned(const OwnedPurchases(lifetime: true));
    store.owned = null;
    await pro.refresh();
    expect(store.queries, 1);
    expect(c.entitlement.source, ProSource.lifetime);
  });

  test('a successful query that lists nothing removes Pro', () async {
    await c.recordOwned(const OwnedPurchases(subscription: ProPlan.monthly));
    store.owned = const OwnedPurchases();
    await pro.refresh();
    expect(c.entitlement.isPro, isFalse);
  });

  test('a pending update shows pending and does not unlock', () async {
    var notified = 0;
    pro.addListener(() => notified++);
    store.emit(ProPlan.yearly, PurchaseOutcome.pending);
    await flush();
    expect(pro.pending, isTrue);
    expect(notified, greaterThan(0));
    expect(c.entitlement.isPro, isFalse);
  });

  test('refresh with nothing pending clears a stuck pending', () async {
    store.emit(ProPlan.yearly, PurchaseOutcome.pending);
    await flush();
    expect(pro.pending, isTrue);
    // The UPI payment failed outside the app: Play just drops it.
    store.owned = const OwnedPurchases();
    store.pendingFound = false;
    await pro.refresh();
    expect(pro.pending, isFalse);
    await pro.buy(ProPlan.yearly);
    expect(store.bought, [ProPlan.yearly]);
  });

  test('refresh that still finds the pending purchase keeps pending', () async {
    store.emit(ProPlan.yearly, PurchaseOutcome.pending);
    await flush();
    store.owned = const OwnedPurchases();
    store.pendingFound = true;
    await pro.refresh();
    expect(pro.pending, isTrue);
    await pro.buy(ProPlan.yearly);
    expect(store.bought, isEmpty);
  });

  test('a pending purchase found on refresh shows pending', () async {
    store.owned = const OwnedPurchases();
    store.pendingFound = true;
    await pro.refresh();
    expect(pro.pending, isTrue);
  });

  test('a failed refresh leaves pending as it was', () async {
    store.emit(ProPlan.yearly, PurchaseOutcome.pending);
    await flush();
    store.owned = null;
    store.pendingFound = false;
    await pro.refresh();
    expect(pro.pending, isTrue);
  });

  test(
    'UPI confirmed while away: refresh unlocks and clears pending',
    () async {
      store.emit(ProPlan.yearly, PurchaseOutcome.pending);
      await flush();
      store.owned = const OwnedPurchases(subscription: ProPlan.yearly);
      store.pendingFound = false;
      await pro.refresh();
      expect(pro.pending, isFalse);
      expect(c.entitlement.source, ProSource.yearly);
    },
  );

  test('purchased then refresh unlocks; canceled leaves it free', () async {
    store.emit(ProPlan.monthly, PurchaseOutcome.canceled);
    await flush();
    expect(c.entitlement.isPro, isFalse);

    store.emit(ProPlan.yearly, PurchaseOutcome.pending);
    await flush();
    store.owned = const OwnedPurchases(subscription: ProPlan.yearly);
    store.emit(ProPlan.yearly, PurchaseOutcome.purchased);
    await flush();
    await flush();
    expect(pro.pending, isFalse);
    expect(c.entitlement.source, ProSource.yearly);
  });

  test('a purchase still unlocks when the follow-up query fails', () async {
    store.owned = null;
    store.emit(ProPlan.lifetime, PurchaseOutcome.purchased);
    await flush();
    await flush();
    expect(c.entitlement.source, ProSource.lifetime);
  });

  test('a just-paid purchase the follow-up query does not list is still '
      'recorded', () async {
    store.owned = const OwnedPurchases();
    store.emit(ProPlan.yearly, PurchaseOutcome.purchased);
    await flush();
    await flush();
    expect(store.queries, 1);
    expect(c.entitlement.source, ProSource.yearly);
  });

  test(
    'a query listing the old plan still records the one just bought',
    () async {
      await c.recordOwned(const OwnedPurchases(subscription: ProPlan.monthly));
      store.owned = const OwnedPurchases(subscription: ProPlan.monthly);
      store.emit(ProPlan.yearly, PurchaseOutcome.purchased);
      await flush();
      await flush();
      expect(c.entitlement.source, ProSource.yearly);
    },
  );

  test(
    'a subscription bought on top of lifetime never downgrades it',
    () async {
      await c.recordOwned(const OwnedPurchases(lifetime: true));
      store.owned = const OwnedPurchases(lifetime: true);
      store.emit(ProPlan.monthly, PurchaseOutcome.purchased);
      await flush();
      await flush();
      expect(c.entitlement.source, ProSource.lifetime);
    },
  );

  test('buying lifetime while subscribed sets '
      'justBoughtLifetimeWhileSubscribed', () async {
    await c.recordOwned(const OwnedPurchases(subscription: ProPlan.monthly));
    await pro.buy(ProPlan.lifetime);
    expect(store.bought, [ProPlan.lifetime]);
    expect(pro.justBoughtLifetimeWhileSubscribed, isFalse);
    store.owned = const OwnedPurchases(
      lifetime: true,
      subscription: ProPlan.monthly,
    );
    store.emit(ProPlan.lifetime, PurchaseOutcome.purchased);
    await flush();
    await flush();
    expect(pro.justBoughtLifetimeWhileSubscribed, isTrue);
    expect(c.entitlement.source, ProSource.lifetime);
  });

  test('buying lifetime while free does not show the cancel note', () async {
    await pro.buy(ProPlan.lifetime);
    store.owned = const OwnedPurchases(lifetime: true);
    store.emit(ProPlan.lifetime, PurchaseOutcome.purchased);
    await flush();
    await flush();
    expect(pro.justBoughtLifetimeWhileSubscribed, isFalse);
  });

  test('restore reports what Play found', () async {
    store.owned = null;
    expect(await pro.restore(), RestoreResult.unavailable);
    store.owned = const OwnedPurchases();
    expect(await pro.restore(), RestoreResult.nothingToRestore);
    store.owned = const OwnedPurchases(lifetime: true);
    expect(await pro.restore(), RestoreResult.restored);
    expect(c.entitlement.source, ProSource.lifetime);
  });

  test('loadOffers keeps the store offers', () async {
    await pro.loadOffers();
    expect(pro.offers.map((o) => o.price), ['₹299.00', '₹49.00', '₹699.00']);
  });

  test('tester builds never query the store', () async {
    final t = controller(allPro: true);
    await t.open();
    final s = FakePurchaseStore(owned: const OwnedPurchases());
    final p = ProService(store: s, controller: t);
    await p.refresh();
    await p.loadOffers();
    expect(s.queries, 0);
    expect(s.offerQueries, 0);
    expect(p.isTester, isTrue);
    p.dispose();
  });

  group('monthlyEquivalent', () {
    test('rounds big amounts to whole units', () {
      expect(monthlyEquivalent('₹299.00', 299), '₹25');
    });
    test('keeps cents for small amounts', () {
      expect(monthlyEquivalent(r'$9.99', 9.99), r'$0.83');
    });
    test('keeps a trailing symbol and a comma decimal', () {
      expect(monthlyEquivalent('9,99 €', 9.99), '0,83 €');
    });
    test('handles grouping in the yearly price', () {
      expect(monthlyEquivalent('Rp 1.299.000', 1299000), 'Rp 108250');
    });
  });

  group('analytics', () {
    test(
      'tracks purchased, canceled and error; pending sends nothing',
      () async {
        final analytics = FakeAnalytics();
        final ctrl = controller(analytics: analytics);
        await ctrl.open();
        final s = FakePurchaseStore(owned: const OwnedPurchases());
        final p = ProService(store: s, controller: ctrl);
        addTearDown(p.dispose);

        s.emit(ProPlan.yearly, PurchaseOutcome.pending);
        await flush();
        expect(analytics.events, isEmpty);

        s.owned = const OwnedPurchases(subscription: ProPlan.yearly);
        s.emit(ProPlan.yearly, PurchaseOutcome.purchased);
        await flush();
        await flush();

        s.emit(ProPlan.monthly, PurchaseOutcome.canceled);
        await flush();

        s.emit(ProPlan.lifetime, PurchaseOutcome.error);
        await flush();

        expect(analytics.events, [
          purchase(ProPlan.yearly, PurchaseResult.success),
          purchase(ProPlan.monthly, PurchaseResult.cancelled),
          purchase(ProPlan.lifetime, PurchaseResult.error),
        ]);
        for (final e in analytics.events) {
          expect(propsAreSafe(e.props), isTrue, reason: '$e');
        }
      },
    );
  });
}
