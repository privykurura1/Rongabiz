import 'package:flutter/material.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../retail_models.dart';
import '../widgets/app_widgets.dart';

class ShiftSalesScreen extends StatelessWidget {
  const ShiftSalesScreen({
    super.key,
    required this.state,
    required this.shop,
    required this.shift,
  });

  final AppState state;
  final Shop shop;
  final WorkShift shift;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${shop.name} sales')),
      body: AppBackground(
        child: StreamBuilder<List<SaleRecord>>(
          stream: state.firebase.shiftSalesStream(
            businessId: shop.businessId,
            shopId: shop.id,
            shiftId: shift.id,
          ),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load sales: ${snapshot.error}'),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final sales = snapshot.data!;
            final salesTotal =
                sales.fold<double>(0, (sum, sale) => sum + sale.total);
            final profitTotal = sales.fold<double>(
              0,
              (sum, sale) => sum + sale.grossProfit,
            );
            final items =
                sales.fold<int>(0, (sum, sale) => sum + sale.quantity);

            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
              children: [
                PremiumHero(
                  eyebrow: 'LIVE SHIFT',
                  title: '\$${salesTotal.toStringAsFixed(2)}\nin sales.',
                  subtitle:
                      'Every transaction on this screen belongs to the current cashier shift and updates in real time.',
                  icon: Icons.point_of_sale_rounded,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: MetricTile(
                        label: 'Gross profit',
                        value: '\$${profitTotal.toStringAsFixed(2)}',
                        icon: Icons.trending_up_rounded,
                        accent: BizColors.emerald,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MetricTile(
                        label: 'Items sold',
                        value: '$items',
                        icon: Icons.shopping_bag_outlined,
                        accent: BizColors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionTitle('Transactions'),
                const SizedBox(height: 10),
                if (sales.isEmpty)
                  const AppCard(
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 42,
                          color: BizColors.muted,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No sales yet',
                          style: TextStyle(
                            color: BizColors.navy,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Use Scan product to record the first sale.',
                          style: TextStyle(color: BizColors.muted),
                        ),
                      ],
                    ),
                  )
                else
                  ...sales.map(
                    (sale) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: BizColors.emerald.withOpacity(.09),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: BizColors.emerald,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${sale.productName} × ${sale.quantity}',
                                    style: const TextStyle(
                                      color: BizColors.navy,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_time(sale.createdAt)} • Profit \$${sale.grossProfit.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: BizColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '\$${sale.total.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: BizColors.navy,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _time(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
