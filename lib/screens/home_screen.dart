import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/app_widgets.dart';
import 'add_entry_sheet.dart';
import 'copilot_screen.dart';
import 'supplier_form_screen.dart';
import 'rfq_form_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.state,
    required this.onOpenNetwork,
  });

  final AppState state;
  final VoidCallback onOpenNetwork;

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
          children: [
            Row(
              children: [
                const BrandMark(size: 46),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RongaBiz',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.5,
                        ),
                      ),
                      Text(
                        'Your AI business manager',
                        style: TextStyle(color: Color(0xFF758197)),
                      ),
                    ],
                  ),
                ),
                if (state.isPro)
                  const Pill('PRO', icon: Icons.workspace_premium_rounded),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(23),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF101827),
                    Color(0xFF164D8D),
                    Color(0xFF13996A),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF164D8D).withOpacity(.20),
                    blurRadius: 32,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Pill(
                    'TODAY',
                    icon: Icons.auto_awesome_rounded,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    state.entries.isEmpty
                        ? 'Start recording your business.'
                        : 'Your business at a glance.',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.7,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.entries.isEmpty
                        ? 'Record your first sale or expense. RongaBiz will turn activity into profit, payment and sourcing insights.'
                        : 'Revenue \$${state.todayRevenue.toStringAsFixed(2)} • Profit \$${state.todayProfit.toStringAsFixed(2)} • Outstanding \$${state.outstanding.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(.82),
                      height: 1.45,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF111827),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CopilotScreen(state: state),
                      ),
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text('Ask RongaBiz'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionTitle('Today'),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.05,
              children: [
                MetricTile(
                  label: 'Revenue',
                  value: '\$${state.todayRevenue.toStringAsFixed(2)}',
                  icon: Icons.trending_up_rounded,
                ),
                MetricTile(
                  label: 'Profit',
                  value: '\$${state.todayProfit.toStringAsFixed(2)}',
                  icon: Icons.insights_rounded,
                ),
                MetricTile(
                  label: 'Expenses',
                  value: '\$${state.todayExpenses.toStringAsFixed(2)}',
                  icon: Icons.receipt_long_rounded,
                ),
                MetricTile(
                  label: 'Outstanding',
                  value: '\$${state.outstanding.toStringAsFixed(2)}',
                  icon: Icons.schedule_send_rounded,
                  caption: 'Customer payments',
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionTitle('Quick actions'),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _ActionTile(
                    icon: Icons.add_chart_rounded,
                    title: 'Record sale',
                    subtitle: 'Track revenue and unpaid customers',
                    onTap: () => showAddEntrySheet(context, state),
                  ),
                  const Divider(height: 1),
                  _ActionTile(
                    icon: Icons.person_add_alt_1_rounded,
                    title: 'Add supplier',
                    subtitle: 'Keep private or contribute to the network',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SupplierFormScreen(state: state),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _ActionTile(
                    icon: Icons.request_quote_rounded,
                    title: 'Post RFQ',
                    subtitle: 'Let suppliers compete for your request',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RfqFormScreen(state: state),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionTitle('Decentralization opportunity'),
            const SizedBox(height: 12),
            AppCard(
              onTap: onOpenNetwork,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 25,
                    backgroundColor: Color(0xFFE7F8F1),
                    child: Icon(
                      Icons.travel_explore_rounded,
                      color: Color(0xFF13996A),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Demand exists beyond the CBD',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'RongaBiz can expose areas where businesses repeatedly source products from far away, helping suppliers plan delivery routes, agents and new locations.',
                          style: TextStyle(
                            color: Color(0xFF69768A),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios_rounded, size: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(.09),
        child: Icon(icon),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
