import 'package:flutter/material.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../retail_models.dart';
import '../widgets/app_widgets.dart';
import 'owner_reports_screen.dart';
import 'paywall_screen.dart';
import 'shops_management_screen.dart';
import 'workers_management_screen.dart';

class OwnerDashboard extends StatelessWidget {
  const OwnerDashboard({
    super.key,
    required this.state,
    required this.profile,
  });

  final AppState state;
  final UserProfile profile;

  void _openPro(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaywallScreen(state: state),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final businessId = profile.businessId!;

    return StreamBuilder<Business?>(
      stream: state.firebase.businessStream(businessId),
      builder: (context, businessSnapshot) {
        final business = businessSnapshot.data;

        return Scaffold(
          body: AppBackground(
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                children: [
                  Row(
                    children: [
                      const BrandMark(size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              business?.name ?? 'Your business',
                              style: const TextStyle(
                                color: BizColors.navy,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Owner • ${profile.name}',
                              style: const TextStyle(
                                color: BizColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (state.isPro)
                        const Pill(
                          'PRO',
                          icon: Icons.workspace_premium_rounded,
                          color: BizColors.gold,
                        ),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'pro') _openPro(context);
                          if (value == 'logout') {
                            state.stopNetworkListeners();
                            state.firebase.signOut();
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'pro',
                            child: Text('RongaBiz Pro'),
                          ),
                          const PopupMenuItem(
                            value: 'logout',
                            child: Text('Sign out'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  PremiumHero(
                    eyebrow: state.isPro ? 'OWNER COMMAND CENTER • PRO' : 'OWNER COMMAND CENTER',
                    title: 'Every shop.\nOne clear view.',
                    subtitle: state.isPro
                        ? 'Manage your people and branches, then open Pro intelligence for live updates and shift reports.'
                        : 'Create shops and assign workers for free. Upgrade when you want owner reports and live business updates.',
                    icon: Icons.dashboard_customize_outlined,
                    action: state.isPro
                        ? SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: BizColors.navy,
                              ),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => OwnerReportsScreen(
                                    state: state,
                                    businessId: businessId,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.analytics_outlined),
                              label: const Text('Open reports & updates'),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 20),
                  StreamBuilder<List<Shop>>(
                    stream: state.firebase.shopsStream(businessId),
                    builder: (context, shopSnapshot) {
                      final shops = shopSnapshot.data ?? const <Shop>[];

                      return StreamBuilder<List<UserProfile>>(
                        stream: state.firebase.workersStream(businessId),
                        builder: (context, workerSnapshot) {
                          final workers =
                              workerSnapshot.data ?? const <UserProfile>[];

                          return Row(
                            children: [
                              Expanded(
                                child: MetricTile(
                                  label: 'Shops',
                                  value: '${shops.length}',
                                  icon: Icons.storefront_outlined,
                                  accent: BizColors.blue,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: MetricTile(
                                  label: 'Workers',
                                  value: '${workers.length}',
                                  icon: Icons.groups_2_outlined,
                                  accent: BizColors.emerald,
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  const SectionTitle('Manage business'),
                  const SizedBox(height: 10),
                  PremiumListTile(
                    icon: Icons.add_business_outlined,
                    title: 'Shops',
                    subtitle: 'Create branches and manage shop access',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ShopsManagementScreen(
                          state: state,
                          businessId: businessId,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  PremiumListTile(
                    icon: Icons.manage_accounts_outlined,
                    title: 'Workers',
                    subtitle: 'Create cashier/manager accounts and assign shops',
                    accent: BizColors.emerald,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WorkersManagementScreen(
                          state: state,
                          businessId: businessId,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SectionTitle('Owner intelligence'),
                  const SizedBox(height: 10),
                  if (!state.isPro)
                    PremiumLockCard(
                      title: 'Reports & live updates',
                      subtitle:
                          'Shift reports, sales, profit, cash variance and live branch activity are available with RongaBiz Pro.',
                      onUpgrade: () => _openPro(context),
                    )
                  else
                    Column(
                      children: [
                        PremiumListTile(
                          icon: Icons.analytics_outlined,
                          title: 'Reports & live updates',
                          subtitle:
                              'See completed shift reports and active shops in real time',
                          accent: BizColors.gold,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OwnerReportsScreen(
                                state: state,
                                businessId: businessId,
                              ),
                            ),
                          ),
                          trailing: const Pill(
                            'PRO',
                            icon: Icons.workspace_premium_rounded,
                            color: BizColors.gold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        StreamBuilder<List<ShiftReport>>(
                          stream: state.firebase.reportsStream(businessId),
                          builder: (context, snapshot) {
                            final reports =
                                snapshot.data ?? const <ShiftReport>[];
                            if (reports.isEmpty) {
                              return const AppCard(
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.notifications_none_rounded,
                                      color: BizColors.muted,
                                    ),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Your latest shift update will appear here after a worker closes a shift.',
                                        style: TextStyle(
                                          color: BizColors.muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            final latest = reports.first;
                            return AppCard(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => OwnerReportsScreen(
                                    state: state,
                                    businessId: businessId,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: BizColors.emerald.withOpacity(.10),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Icon(
                                      Icons.notifications_active_outlined,
                                      color: BizColors.emerald,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Latest update',
                                          style: TextStyle(
                                            color: BizColors.muted,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${latest.shopName} • ${latest.workerName}',
                                          style: const TextStyle(
                                            color: BizColors.navy,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Sales \$${latest.totalSales.toStringAsFixed(2)} • Profit \$${latest.grossProfit.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            color: BizColors.muted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  Text(
                    state.isPro
                        ? 'Pro intelligence is active. Reports are generated automatically when workers close shifts.'
                        : 'Free includes shop and worker management. Pro unlocks owner reporting and live monitoring.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: BizColors.muted,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
