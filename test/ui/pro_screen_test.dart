import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/controller/stick_controller.dart';
import 'package:stick/controller/stick_scope.dart';
import 'package:stick/data/database.dart' as db_;
import 'package:stick/data/repository.dart';
import 'package:stick/domain/analytics_events.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/domain/tiers.dart';
import 'package:stick/services/analytics.dart';
import 'package:stick/services/pro_service.dart';
import 'package:stick/services/purchase_store.dart';
import 'package:stick/theme.dart';
import 'package:stick/ui/contact/talk_screen.dart';
import 'package:stick/controller/pro_scope.dart';
import 'package:stick/ui/pro/pro_screen.dart';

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
  late FakePurchaseStore store;
  late List<Uri> links;

  setUp(() {
    db = db_.StickDatabase.forTesting(NativeDatabase.memory());
    store = FakePurchaseStore();
    links = [];
  });
  tearDown(() => db.close());

  Future<(StickController, ProService)> pump(
    WidgetTester t, {
    bool allPro = false,
    OwnedPurchases? owned,
    Feature? highlight,
    Analytics analytics = const NoopAnalytics(),
  }) async {
    final c = StickController(
      repo: StickRepository(db),
      clock: () => DateTime(2026, 11, 28, 12),
      reminders: NoSink(),
      analytics: analytics,
      allPro: allPro,
    );
    await t.runAsync(() async {
      await c.open();
      if (owned != null) await c.recordOwned(owned);
    });
    final pro = ProService(store: store, controller: c);
    addTearDown(pro.dispose);
    await t.pumpWidget(
      StickScope(
        controller: c,
        child: ProScope(
          service: pro,
          child: MaterialApp(
            theme: stickTheme(),
            home: ProScreen(
              highlight: highlight,
              openLink: (u) async {
                links.add(u);
                return true;
              },
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return (c, pro);
  }

  testWidgets('yearly is preselected and the button says Start 7-day free '
      'trial', (t) async {
    await pump(t);
    expect(find.text('Best value'), findsOneWidget);
    expect(find.text('Start 7-day free trial'), findsOneWidget);
    expect(
      find.text(
        '7 days free, then ₹299.00/year. Cancel anytime in Google Play.',
      ),
      findsOneWidget,
    );
    await t.tap(find.text('Start 7-day free trial'));
    await t.pumpAndSettle();
    expect(store.bought, [ProPlan.yearly]);

    await t.tap(find.text('Monthly'));
    await t.pumpAndSettle();
    expect(find.text('Start 7-day free trial'), findsNothing);
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    expect(store.bought, [ProPlan.yearly, ProPlan.monthly]);
  });

  testWidgets('prices come from the store offers', (t) async {
    await pump(t);
    expect(find.text('₹299.00/year · 7 days free · ₹25/mo'), findsOneWidget);
    expect(find.text('₹49.00/month'), findsOneWidget);
    expect(find.text('₹699.00 once · yours forever'), findsOneWidget);
  });

  testWidgets('a yearly offer without a trial says Continue', (t) async {
    store.offerList = const [
      ProOffer(
        plan: ProPlan.yearly,
        price: r'$9.99',
        monthlyEquivalent: r'$0.83',
      ),
      ProOffer(plan: ProPlan.monthly, price: r'$1.99'),
    ];
    await pump(t);
    expect(find.text(r'$9.99/year · $0.83/mo'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.textContaining('days free'), findsNothing);
  });

  testWidgets('the highlighted feature is bold', (t) async {
    await pump(t, highlight: Feature.history);
    final style = t.widget<Text>(find.text('History heat map')).style;
    expect(style?.fontWeight, FontWeight.w700);
  });

  testWidgets('pending shows the pending note and disables buying', (t) async {
    await pump(t);
    store.emit(ProPlan.yearly, PurchaseOutcome.pending);
    await t.pumpAndSettle();
    expect(
      find.text('Payment pending: Pro unlocks when Google confirms.'),
      findsOneWidget,
    );
    final b = t.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Start 7-day free trial'),
    );
    expect(b.onPressed, isNull);
  });

  testWidgets('pending clears when a refresh finds Pro, and the note goes', (
    t,
  ) async {
    final (c, pro) = await pump(t);
    store.emit(ProPlan.yearly, PurchaseOutcome.pending);
    await t.pumpAndSettle();
    store.owned = const OwnedPurchases(subscription: ProPlan.yearly);
    await t.runAsync(pro.refresh);
    await t.pumpAndSettle();
    expect(c.entitlement.source, ProSource.yearly);
    expect(find.text('You have Stick Pro (Yearly)'), findsOneWidget);
    expect(
      find.text('Payment pending: Pro unlocks when Google confirms.'),
      findsNothing,
    );
  });

  testWidgets('a failed UPI payment re-enables buying after refresh', (
    t,
  ) async {
    final (_, pro) = await pump(t);
    store.emit(ProPlan.yearly, PurchaseOutcome.pending);
    await t.pumpAndSettle();
    store.owned = const OwnedPurchases();
    await t.runAsync(pro.refresh);
    await t.pumpAndSettle();
    expect(
      find.text('Payment pending: Pro unlocks when Google confirms.'),
      findsNothing,
    );
    final b = t.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Start 7-day free trial'),
    );
    expect(b.onPressed, isNotNull);
  });

  testWidgets('Pro users see their plan and Manage subscription', (t) async {
    await pump(t, owned: const OwnedPurchases(subscription: ProPlan.yearly));
    expect(find.text('You have Stick Pro (Yearly)'), findsOneWidget);
    await t.tap(find.text('Manage subscription'));
    await t.pumpAndSettle();
    expect(store.manageOpened, 1);
  });

  testWidgets('lifetime owners see no buy button and no Manage subscription', (
    t,
  ) async {
    await pump(t, owned: const OwnedPurchases(lifetime: true));
    expect(find.text('You have Stick Pro (Lifetime)'), findsOneWidget);
    expect(find.text('Manage subscription'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('after buying lifetime while subscribed, the cancel note shows', (
    t,
  ) async {
    final (c, pro) = await pump(
      t,
      owned: const OwnedPurchases(subscription: ProPlan.monthly),
    );
    await t.tap(find.text('Lifetime'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Continue'));
    await t.pumpAndSettle();
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    expect(store.bought, [ProPlan.lifetime]);
    store.owned = const OwnedPurchases(
      lifetime: true,
      subscription: ProPlan.monthly,
    );
    store.emit(ProPlan.lifetime, PurchaseOutcome.purchased);
    // The database work behind recordOwned needs real time.
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(c.entitlement.source, ProSource.lifetime);
    expect(
      find.text(
        'You now own Pro forever. Cancel your subscription in Google Play so '
        'it stops renewing.',
      ),
      findsOneWidget,
    );
    await t.tap(find.text('Manage subscription'));
    await t.pumpAndSettle();
    expect(store.manageOpened, 1);
    expect(pro.justBoughtLifetimeWhileSubscribed, isTrue);
  });

  testWidgets('tester builds say everything is unlocked and show no buy '
      'button', (t) async {
    await pump(t, allPro: true);
    expect(find.text('Testing build: everything is unlocked.'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.text('Best value'), findsNothing);
    expect(store.offerQueries, 0);
  });

  testWidgets('Terms and Privacy open the website', (t) async {
    await pump(t);
    await t.scrollUntilVisible(find.text('Terms'), 200);
    await t.pumpAndSettle();
    await t.tap(find.text('Terms'));
    await t.tap(find.text('Privacy'));
    await t.pumpAndSettle();
    expect(links.map((u) => '$u'), [
      'https://sdd410.github.io/apps/stick/terms/',
      'https://sdd410.github.io/apps/stick/privacy/',
    ]);
  });

  testWidgets('Restore purchases says what Play found', (t) async {
    await pump(t);
    store.owned = const OwnedPurchases();
    await t.scrollUntilVisible(find.text('Restore purchases'), 200);
    await t.pumpAndSettle();
    await t.tap(find.text('Restore purchases'));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump();
    }
    expect(find.text('Nothing to restore'), findsOneWidget);
  });

  testWidgets('Want something else opens Talk to the developer', (t) async {
    await pump(t);
    await t.scrollUntilVisible(
      find.text('Want something else? Tell me →'),
      200,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Want something else? Tell me →'));
    await t.pumpAndSettle();
    expect(find.byType(TalkScreen), findsOneWidget);
  });

  testWidgets('pumping ProScreen tracks paywall_viewed with highlight', (
    t,
  ) async {
    final analytics = FakeAnalytics();
    await pump(t, highlight: Feature.history, analytics: analytics);
    expect(analytics.events, [paywallViewed(Feature.history)]);
    for (final e in analytics.events) {
      expect(propsAreSafe(e.props), isTrue, reason: '$e');
    }
  });
}
