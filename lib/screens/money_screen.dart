import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets/app_widgets.dart';
import 'add_entry_sheet.dart';

class MoneyScreen extends StatelessWidget {
  const MoneyScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Money',
      subtitle: 'See business activity in a cleaner ledger with clearer sales and expense signals.',
      actions: [
        ActionIconButton(
          icon: Icons.add_circle_outline_rounded,
          onTap: () => showAddEntrySheet(context, state),
        ),
      ],
      header: AppHeaderCard(
        eyebrow: 'CASHFLOW',
        title: state.entries.isEmpty ? 'Start tracking\nbusiness movement.' : 'Your money,\none simple timeline.',
        subtitle: state.entries.isEmpty
            ? 'Record the first sale or expense and RongaBiz will begin building your business picture.'
            : 'Revenue, expenses and outstanding payments are shown in one place so the owner always knows what is happening.',
        icon: Icons.account_balance_wallet_outlined,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddEntrySheet(context, state),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Record'),
      ),
      body: state.entries.isEmpty
          ? AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No business activity yet',
              message: 'Record your first sale or expense to begin building reports and performance visibility.',
              action: FilledButton.icon(
                onPressed: () => showAddEntrySheet(context, state),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Record first activity'),
              ),
            )
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: MetricTile(
                        label: 'Revenue',
                        value: '\$${state.todayRevenue.toStringAsFixed(2)}',
                        icon: Icons.trending_up_rounded,
                        accent: BizColors.emerald,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: MetricTile(
                        label: 'Expenses',
                        value: '\$${state.todayExpenses.toStringAsFixed(2)}',
                        icon: Icons.trending_down_rounded,
                        accent: BizColors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const SectionTitle('Activity timeline'),
                const SectionCaption('A human-friendly list of what came in, what went out and what is still outstanding.'),
                const SizedBox(height: 12),
                ...state.entries.map((entry) {
                  final sale = entry.type == EntryType.sale;
                  final subtitle = sale && !entry.paid
                      ? '${entry.customer.isEmpty ? 'Customer' : entry.customer} • Unpaid'
                      : sale
                          ? 'Sale • Paid'
                          : 'Expense';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: sale
                                  ? BizColors.emerald.withOpacity(.10)
                                  : BizColors.red.withOpacity(.10),
                              borderRadius: BorderRadius.circular(17),
                            ),
                            child: Icon(
                              sale
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              color: sale ? BizColors.emerald : BizColors.red,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.note,
                                  style: const TextStyle(
                                    color: BizColors.navy,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  subtitle,
                                  style: const TextStyle(
                                    color: BizColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${sale ? '+' : '-'}\$${entry.amount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: sale ? BizColors.emerald : BizColors.red,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
