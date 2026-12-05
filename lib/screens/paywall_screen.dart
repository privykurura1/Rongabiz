import 'package:flutter/material.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../app_state.dart';
// TODO: adjust this path to wherever revenue_cat_service.dart lives.
import '../services/revenuecat_service.dart';
import '../widgets/app_widgets.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({
    super.key,
    required this.state,
  });

  final AppState state;

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  Offering? offering;

  bool loading = true;
  bool purchasing = false;
  bool restoring = false;

  String? error;

  @override
  void initState() {
    super.initState();
    _refreshAndLoad();
  }

  void _showMessage(String message) {
    if (!mounted || message.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _refreshAndLoad() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }

    try {
      // Ask RevenueCat for the latest CustomerInfo first.
      await widget.state.refreshProStatus();

      // Always load the offering (even when Pro), so the buttons are ready
      // if Pro later expires while this screen is open.
      if (widget.state.revenueCat.configured) {
        offering = await widget.state.revenueCat.currentOffering();
      }
    } catch (e) {
      error = '$e';
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> _buy(Package package) async {
    if (purchasing) return;

    setState(() {
      purchasing = true;
      error = null;
    });

    try {
      final outcome = await widget.state.revenueCat.purchase(package);

      // User closed the Google Play sheet: change nothing, show nothing.
      if (outcome == PurchaseOutcome.cancelled) return;

      widget.state.setPro(outcome == PurchaseOutcome.proActive);

      if (!mounted) return;
      setState(() {});

      final message = switch (outcome) {
        PurchaseOutcome.proActive => 'RongaBiz Pro is active.',
        PurchaseOutcome.ownedButNotRestored =>
        'Google Play says this subscription is already owned, possibly by '
            'another Google account on this phone. Check Play Store → '
            'Payments & subscriptions.',
        PurchaseOutcome.noEntitlement =>
        'Payment went through, but Pro was not activated. '
            'Please contact support.',
        PurchaseOutcome.cancelled => '',
      };

      _showMessage(message);
    } catch (e) {
      _showMessage('Purchase failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          purchasing = false;
        });
      }
    }
  }

  Future<void> _restore() async {
    if (restoring) return;

    setState(() {
      restoring = true;
      error = null;
    });

    try {
      final success = await widget.state.revenueCat.restore();

      widget.state.setPro(success);

      if (!mounted) return;
      setState(() {});

      _showMessage(
        success
            ? 'RongaBiz Pro access restored.'
            : 'No active subscription was found for the Google account '
            'signed in to the Play Store.',
      );
    } catch (e) {
      _showMessage('Restore failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          restoring = false;
        });
      }
    }
  }

  String _buttonLabel(Package package) {
    final rc = widget.state.revenueCat;
    final price = rc.priceText(package);

    if (rc.hasFreeTrial(package)) {
      return '${rc.freeTrialText(package) ?? 'Free trial'} • then $price';
    }
    return '${package.storeProduct.title} — $price';
  }

  @override
  Widget build(BuildContext context) {
    final isPro = widget.state.isPro;
    final packages = offering?.availablePackages ?? const <Package>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(isPro ? 'RongaBiz Pro' : 'Upgrade to Pro'),
      ),
      body: AppBackground(
        child: RefreshIndicator(
          onRefresh: _refreshAndLoad,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              if (isPro)
                _buildActiveProCard(context)
              else
                _buildUpgradeHero(context),

              const SizedBox(height: 16),

              const AppCard(
                child: Column(
                  children: [
                    _Benefit(
                      icon: Icons.request_quote_rounded,
                      text: 'Unlimited RFQs and supplier comparisons',
                    ),
                    Divider(height: 22),
                    _Benefit(
                      icon: Icons.travel_explore_rounded,
                      text: 'Demand-gap and decentralization insights',
                    ),
                    Divider(height: 22),
                    _Benefit(
                      icon: Icons.auto_awesome_rounded,
                      text: 'Advanced business intelligence',
                    ),
                    Divider(height: 22),
                    _Benefit(
                      icon: Icons.analytics_outlined,
                      text: 'Business and supplier performance reports',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Once Pro is active, never render a purchase button — that is
              // what leads to ITEM_ALREADY_OWNED.
              if (isPro) ...[
                AppCard(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        size: 42,
                        color: Color(0xFF13996A),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Subscription active',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Your Google Play subscription is connected to this '
                            'RongaBiz account. Pro features stay unlocked while '
                            'the subscription is active.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF69768A),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.tonalIcon(
                        onPressed: loading ? null : _refreshAndLoad,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Refresh subscription'),
                      ),
                    ],
                  ),
                ),
              ] else if (loading) ...[
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                ),
              ] else if (!widget.state.revenueCat.configured) ...[
                const AppCard(
                  child: Text(
                    'Subscriptions are not available right now. '
                        'Please try again later.',
                    textAlign: TextAlign.center,
                    style: TextStyle(height: 1.45),
                  ),
                ),
              ] else if (packages.isEmpty) ...[
                AppCard(
                  child: Column(
                    children: [
                      const Text(
                        'No subscription plans could be loaded. '
                            'Pull down to try again.',
                        textAlign: TextAlign.center,
                        style: TextStyle(height: 1.45),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: _refreshAndLoad,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                ...packages.map(
                      (package) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FilledButton(
                      onPressed: (purchasing || restoring)
                          ? null
                          : () => _buy(package),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: purchasing
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                            : Text(
                          _buttonLabel(package),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 4),

                TextButton.icon(
                  onPressed: (restoring || purchasing) ? null : _restore,
                  icon: restoring
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.restore_rounded),
                  label: Text(
                    restoring ? 'Restoring...' : 'Restore purchases',
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Payment uses the Google account signed in to the Play '
                      'Store on this phone.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF69768A),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],

              if (error != null) ...[
                const SizedBox(height: 12),
                AppCard(
                  child: SelectableText(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveProCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0C3B2E),
            Color(0xFF13996A),
            Color(0xFF1E63FF),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            size: 58,
            color: Colors.white,
          ),
          SizedBox(height: 12),
          Text(
            'RongaBiz Pro is active',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Your premium access is unlocked.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFFE5F5EF),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpgradeHero(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF101827),
            Color(0xFF164D8D),
            Color(0xFF13996A),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.workspace_premium_rounded,
            size: 56,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            'Upgrade to RongaBiz Pro',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Unlock multi-shop intelligence, advanced reports and premium '
                'business tools.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(.82),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          backgroundColor:
          Theme.of(context).colorScheme.primary.withOpacity(.10),
          child: Icon(icon),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}