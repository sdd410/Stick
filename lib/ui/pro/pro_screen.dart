import 'dart:async';

import 'package:flutter/material.dart';

import '../../app.dart' show openTalkToDeveloper;
import '../../controller/pro_scope.dart';
import '../../controller/stick_scope.dart';
import '../../domain/analytics_events.dart';
import '../../domain/entitlement.dart';
import '../../domain/tiers.dart';
import '../../services/contact.dart';
import '../../services/pro_service.dart';
import '../../services/purchase_store.dart';
import '../../theme.dart';

final termsUrl = Uri.parse('https://sdd410.github.io/apps/stick/terms/');
final privacyUrl = Uri.parse('https://sdd410.github.io/apps/stick/privacy/');

const _featureText = {
  Feature.multipleHabits: 'More than one habit (with the goal-hopping nudge)',
  Feature.homeWidget: 'Home-screen widget',
  Feature.history: 'History heat map',
};

String planName(ProPlan p) => switch (p) {
  ProPlan.monthly => 'Monthly',
  ProPlan.yearly => 'Yearly',
  ProPlan.lifetime => 'Lifetime',
};

String _sourceName(ProSource s) => switch (s) {
  ProSource.monthly => 'Monthly',
  ProSource.yearly => 'Yearly',
  ProSource.lifetime => 'Lifetime',
  ProSource.tester => 'Tester',
};

/// The paywall: what Pro adds, Play's prices and the plan the user has.
/// No countdowns, no strike-through prices; every price comes from Play.
class ProScreen extends StatefulWidget {
  const ProScreen({
    super.key,
    this.highlight,
    this.openLink = openExternalLink,
  });

  /// The locked feature that opened this screen, shown in bold.
  final Feature? highlight;
  final LinkOpener openLink;

  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  ProPlan? _picked;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final pro = ProScope.of(context);
    // Not during build: loading notifies listeners.
    scheduleMicrotask(pro.loadOffers);
    StickScope.of(context).track(paywallViewed(widget.highlight));
  }

  /// The plans this user can still buy, in display order.
  List<ProOffer> _buyable(ProService pro, Entitlement e) {
    final allowed = switch (e.source) {
      null => ProPlan.values.toSet(),
      ProSource.monthly => {ProPlan.yearly, ProPlan.lifetime},
      ProSource.yearly => {ProPlan.lifetime},
      ProSource.lifetime || ProSource.tester => <ProPlan>{},
    };
    const order = [ProPlan.yearly, ProPlan.monthly, ProPlan.lifetime];
    return [
      for (final plan in order)
        ...pro.offers.where((o) => o.plan == plan && allowed.contains(plan)),
    ];
  }

  Future<void> _restore(ProService pro) async {
    final r = await pro.restore();
    if (!mounted) return;
    final text = switch (r) {
      RestoreResult.restored => 'Restored',
      RestoreResult.nothingToRestore => 'Nothing to restore',
      RestoreResult.unavailable =>
        "Couldn't reach Google Play. Try again later.",
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final pro = ProScope.of(context);
    final e = StickScope.of(context).entitlement;
    final text = Theme.of(context).textTheme;
    final buyable = _buyable(pro, e);
    final selected =
        buyable.where((o) => o.plan == _picked).firstOrNull ??
        buyable.firstOrNull;
    final source = e.source;

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text('Stick Pro', style: text.headlineMedium),
          const SizedBox(height: 16),
          for (final f in Feature.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('✓  ', style: TextStyle(color: StickColors.lime)),
                  Expanded(
                    child: Text(
                      _featureText[f]!,
                      style: f == widget.highlight
                          ? const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontVariations: [FontVariation('wght', 700)],
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          if (source == ProSource.tester)
            const Text('Testing build: everything is unlocked.')
          else ...[
            if (source != null) ...[
              Text(
                'You have Stick Pro (${_sourceName(source)})',
                style: text.titleMedium,
              ),
              if (source == ProSource.monthly || source == ProSource.yearly)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: pro.openManageSubscriptions,
                    child: const Text('Manage subscription'),
                  ),
                ),
              const SizedBox(height: 16),
            ],
            if (pro.justBoughtLifetimeWhileSubscribed) ...[
              const Text(
                'You now own Pro forever. Cancel your subscription in Google '
                'Play so it stops renewing.',
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: pro.openManageSubscriptions,
                  child: const Text('Manage subscription'),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (pro.pending) ...[
              const Text('Payment pending: Pro unlocks when Google confirms.'),
              const SizedBox(height: 16),
            ],
            if (source != ProSource.lifetime) ..._plans(pro, buyable, selected),
          ],
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (source != ProSource.tester) ...[
                TextButton(
                  onPressed: () => _restore(pro),
                  child: const Text('Restore purchases'),
                ),
                const Text('·', style: TextStyle(color: StickColors.muted)),
              ],
              TextButton(
                onPressed: () => widget.openLink(termsUrl),
                child: const Text('Terms'),
              ),
              const Text('·', style: TextStyle(color: StickColors.muted)),
              TextButton(
                onPressed: () => widget.openLink(privacyUrl),
                child: const Text('Privacy'),
              ),
            ],
          ),
          Center(
            child: TextButton(
              onPressed: () => openTalkToDeveloper(context),
              child: const Text('Want something else? Tell me →'),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _plans(
    ProService pro,
    List<ProOffer> buyable,
    ProOffer? selected,
  ) {
    if (!pro.offersLoaded) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (selected == null) {
      return const [
        Text(
          "Google Play isn't available right now. Try again later.",
          style: TextStyle(color: StickColors.muted),
        ),
      ];
    }
    final trial = selected.plan == ProPlan.yearly ? selected.trialDays : null;
    final canBuy = !pro.busy && !pro.pending;
    return [
      for (final o in buyable)
        _PlanCard(
          offer: o,
          selected: o.plan == selected.plan,
          onTap: () => setState(() => _picked = o.plan),
        ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: canBuy ? () => pro.buy(selected.plan) : null,
        child: Text(trial != null ? 'Start $trial-day free trial' : 'Continue'),
      ),
      const SizedBox(height: 8),
      Text(
        _terms(selected, trial),
        textAlign: TextAlign.center,
        style: const TextStyle(color: StickColors.muted),
      ),
      if (pro.lastOutcome == PurchaseOutcome.error) ...[
        const SizedBox(height: 8),
        const Text(
          "That didn't go through. Try again.",
          textAlign: TextAlign.center,
        ),
      ],
    ];
  }

  String _terms(ProOffer o, int? trial) => switch (o.plan) {
    ProPlan.yearly when trial != null =>
      '$trial days free, then ${o.price}/year. Cancel anytime in Google Play.',
    ProPlan.yearly => '${o.price}/year. Cancel anytime in Google Play.',
    ProPlan.monthly => '${o.price}/month. Cancel anytime in Google Play.',
    ProPlan.lifetime => '${o.price} once. No subscription.',
  };
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.offer,
    required this.selected,
    required this.onTap,
  });

  final ProOffer offer;
  final bool selected;
  final VoidCallback onTap;

  String get _detail {
    final o = offer;
    return switch (o.plan) {
      ProPlan.yearly => [
        '${o.price}/year',
        if (o.trialDays != null) '${o.trialDays} days free',
        if (o.monthlyEquivalent != null) '${o.monthlyEquivalent}/mo',
      ].join(' · '),
      ProPlan.monthly => '${o.price}/month',
      ProPlan.lifetime => '${o.price} once · yours forever',
    };
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? StickColors.lime : StickColors.muted,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Semantics(
          selected: selected,
          button: true,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      planName(offer.plan),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (offer.plan == ProPlan.yearly) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: StickColors.lime,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Best value',
                          style: TextStyle(
                            color: StickColors.bg,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontVariations: [FontVariation('wght', 600)],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(_detail),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
