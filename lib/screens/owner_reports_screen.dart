import 'package:flutter/material.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../retail_models.dart';
import '../widgets/app_widgets.dart';
import 'paywall_screen.dart';

class OwnerReportsScreen extends StatelessWidget {
  const OwnerReportsScreen({
    super.key,
    required this.state,
    required this.businessId,
  });

  final AppState state;
  final String businessId;

  @override
  Widget build(BuildContext context) {
    if (!state.isPro) {
      return Scaffold(
        body: AppBackground(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
              children: [
                const AppTopBar(
                  title: 'Business intelligence',
                  subtitle: 'Owner reporting and live multi-shop monitoring.',
                ),
                const SizedBox(height: 18),
                PremiumLockCard(
                  title: 'Business intelligence is a Pro feature',
                  subtitle:
                      'Unlock live branch activity, shift reports, branch rankings, profit trends and cash variance alerts.',
                  onUpgrade: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PaywallScreen(state: state),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: StreamBuilder<List<ShiftReport>>(
            stream: state.firebase.reportsStream(businessId),
            builder: (context, reportSnapshot) {
              final reports = reportSnapshot.data ?? const <ShiftReport>[];
              final analytics = _Analytics.from(reports);

              return StreamBuilder<List<WorkShift>>(
                stream: state.firebase.openShiftsStream(businessId),
                builder: (context, shiftSnapshot) {
                  final shifts = shiftSnapshot.data ?? const <WorkShift>[];

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 34),
                    children: [
                      AppTopBar(
                        title: 'Business intelligence',
                        subtitle: 'Live owner view across every RongaBiz shop.',
                        actions: const [
                          Pill(
                            'PRO LIVE',
                            icon: Icons.sensors_rounded,
                            color: BizColors.emerald,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      PremiumHero(
                        eyebrow: 'RONGABIZ PRO',
                        title: analytics.reports.isEmpty
                            ? 'Your business\ncommand centre.'
                            : 'Performance you can\nact on immediately.',
                        subtitle: analytics.reports.isEmpty
                            ? 'Complete a shift and RongaBiz will automatically turn shop activity into owner-level intelligence.'
                            : '${analytics.periodLabel} • ${analytics.reports.length} completed shifts • ${shifts.length} live now.',
                        icon: Icons.query_stats_rounded,
                        action: analytics.reports.isEmpty
                            ? null
                            : Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  DarkPill(
                                    analytics.salesTrendLabel,
                                    icon: analytics.salesTrend >= 0
                                        ? Icons.trending_up_rounded
                                        : Icons.trending_down_rounded,
                                  ),
                                  DarkPill(
                                    '${analytics.cashAlertCount} cash alerts',
                                    icon: Icons.account_balance_wallet_outlined,
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: MetricTile(
                              label: 'Sales',
                              value: '\$${analytics.sales.toStringAsFixed(0)}',
                              icon: Icons.payments_outlined,
                              accent: BizColors.blue,
                              caption: analytics.salesTrendLabel,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: MetricTile(
                              label: 'Net profit',
                              value: '\$${analytics.netProfit.toStringAsFixed(0)}',
                              icon: Icons.trending_up_rounded,
                              accent: BizColors.emerald,
                              caption: '${analytics.netMargin.toStringAsFixed(1)}% margin',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: MetricTile(
                              label: 'Expenses',
                              value: '\$${analytics.expenses.toStringAsFixed(0)}',
                              icon: Icons.receipt_long_outlined,
                              accent: Colors.orange,
                              caption: '${analytics.reports.length} shifts',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: MetricTile(
                              label: 'Live shifts',
                              value: '${shifts.length}',
                              icon: Icons.sensors_rounded,
                              accent: BizColors.emerald,
                              caption: shifts.isEmpty ? 'No branch live' : 'Active now',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const SectionTitle('Owner attention'),
                      const SectionCaption(
                        'RongaBiz highlights the things worth checking instead of making you read every report.',
                      ),
                      const SizedBox(height: 10),
                      if (analytics.reports.isEmpty)
                        const AppEmptyState(
                          icon: Icons.insights_outlined,
                          title: 'Intelligence starts after the first shift',
                          message:
                              'When a worker closes a shift, RongaBiz will automatically calculate performance, branch rankings and cash variance.',
                          accent: BizColors.emerald,
                        )
                      else
                        _AttentionCard(analytics: analytics),
                      const SizedBox(height: 24),
                      const SectionTitle('Live now'),
                      const SectionCaption(
                        'See which shops are currently operating without phoning each branch.',
                      ),
                      const SizedBox(height: 10),
                      if (shifts.isEmpty)
                        const AppNotice(
                          title: 'No active shifts',
                          message: 'All branches are currently closed or no worker has opened a shift.',
                          icon: Icons.nights_stay_outlined,
                          color: BizColors.muted,
                        )
                      else
                        ...shifts.map(
                          (shift) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _LiveShiftCard(shift: shift),
                          ),
                        ),
                      if (analytics.reports.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        const SectionTitle('Branch performance'),
                        const SectionCaption(
                          'Compare shops by reported sales and profit for the current reporting window.',
                        ),
                        const SizedBox(height: 10),
                        _BranchLeaderboard(rows: analytics.branchRows),
                        const SizedBox(height: 24),
                        const SectionTitle('Team performance'),
                        const SectionCaption(
                          'See which workers are contributing the most reported sales across completed shifts.',
                        ),
                        const SizedBox(height: 10),
                        _WorkerLeaderboard(rows: analytics.workerRows),
                      ],
                      const SizedBox(height: 24),
                      const SectionTitle('Shift reports'),
                      const SectionCaption(
                        'Every closed shift becomes an auditable owner report automatically.',
                      ),
                      const SizedBox(height: 10),
                      if (reportSnapshot.hasError)
                        AppNotice(
                          title: 'Could not load reports',
                          message: '${reportSnapshot.error}',
                          icon: Icons.error_outline_rounded,
                          color: BizColors.red,
                        )
                      else if (!reportSnapshot.hasData)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (reports.isEmpty)
                        const AppEmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'No completed shifts yet',
                          message:
                              'Reports appear here automatically when a worker closes a shift and declares physical cash.',
                        )
                      else
                        ...reports.map(
                          (report) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ReportCard(report: report),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Analytics {
  _Analytics({
    required this.reports,
    required this.sales,
    required this.grossProfit,
    required this.expenses,
    required this.netProfit,
    required this.netMargin,
    required this.salesTrend,
    required this.branchRows,
    required this.workerRows,
    required this.cashAlertCount,
    required this.totalCashVariance,
    required this.bestShop,
    required this.bestWorker,
  });

  final List<ShiftReport> reports;
  final double sales;
  final double grossProfit;
  final double expenses;
  final double netProfit;
  final double netMargin;
  final double salesTrend;
  final List<_PerformanceRow> branchRows;
  final List<_PerformanceRow> workerRows;
  final int cashAlertCount;
  final double totalCashVariance;
  final String bestShop;
  final String bestWorker;

  String get periodLabel => 'Latest ${reports.length.clamp(1, 60)} reports';

  String get salesTrendLabel {
    if (reports.length < 2) return 'Building trend';
    final sign = salesTrend > 0 ? '+' : '';
    return '$sign${salesTrend.toStringAsFixed(1)}% vs previous period';
  }

  factory _Analytics.from(List<ShiftReport> source) {
    final reports = [...source]..sort((a, b) => b.closedAt.compareTo(a.closedAt));
    final sales = reports.fold<double>(0, (sum, r) => sum + r.totalSales);
    final gross = reports.fold<double>(0, (sum, r) => sum + r.grossProfit);
    final expenses = reports.fold<double>(0, (sum, r) => sum + r.expenses);
    final net = gross - expenses;
    final margin = sales <= 0 ? 0.0 : (net / sales) * 100;

    final half = reports.length ~/ 2;
    double currentSales = sales;
    double previousSales = 0;
    if (half > 0) {
      currentSales = reports.take(half).fold<double>(0, (sum, r) => sum + r.totalSales);
      previousSales = reports.skip(half).take(half).fold<double>(0, (sum, r) => sum + r.totalSales);
    }
    final trend = previousSales <= 0
        ? (currentSales > 0 ? 100.0 : 0.0)
        : ((currentSales - previousSales) / previousSales) * 100;

    final shopMap = <String, _Accumulator>{};
    final workerMap = <String, _Accumulator>{};
    var alerts = 0;
    var variance = 0.0;

    for (final report in reports) {
      final shopKey = report.shopName.trim().isEmpty ? 'Shop' : report.shopName.trim();
      final workerKey = report.workerName.trim().isEmpty ? 'Worker' : report.workerName.trim();

      shopMap.putIfAbsent(shopKey, _Accumulator.new).add(report);
      workerMap.putIfAbsent(workerKey, _Accumulator.new).add(report);

      if (report.cashVariance.abs() >= 0.01) alerts++;
      variance += report.cashVariance;
    }

    List<_PerformanceRow> rowsFrom(Map<String, _Accumulator> map) {
      final rows = map.entries
          .map((e) => _PerformanceRow(
                name: e.key,
                sales: e.value.sales,
                profit: e.value.profit,
                shifts: e.value.shifts,
              ))
          .toList();
      rows.sort((a, b) => b.sales.compareTo(a.sales));
      return rows;
    }

    final branches = rowsFrom(shopMap);
    final workers = rowsFrom(workerMap);

    return _Analytics(
      reports: reports,
      sales: sales,
      grossProfit: gross,
      expenses: expenses,
      netProfit: net,
      netMargin: margin,
      salesTrend: trend,
      branchRows: branches,
      workerRows: workers,
      cashAlertCount: alerts,
      totalCashVariance: variance,
      bestShop: branches.isEmpty ? 'No data yet' : branches.first.name,
      bestWorker: workers.isEmpty ? 'No data yet' : workers.first.name,
    );
  }
}

class _Accumulator {
  double sales = 0;
  double profit = 0;
  int shifts = 0;

  void add(ShiftReport report) {
    sales += report.totalSales;
    profit += report.netAfterExpenses;
    shifts++;
  }
}

class _PerformanceRow {
  const _PerformanceRow({
    required this.name,
    required this.sales,
    required this.profit,
    required this.shifts,
  });

  final String name;
  final double sales;
  final double profit;
  final int shifts;
}

class _AttentionCard extends StatelessWidget {
  const _AttentionCard({required this.analytics});
  final _Analytics analytics;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          _InsightRow(
            icon: Icons.emoji_events_outlined,
            color: BizColors.gold,
            title: 'Best-performing shop',
            value: analytics.bestShop,
          ),
          const Divider(height: 26),
          _InsightRow(
            icon: Icons.workspace_premium_outlined,
            color: BizColors.blue,
            title: 'Top worker by reported sales',
            value: analytics.bestWorker,
          ),
          const Divider(height: 26),
          _InsightRow(
            icon: analytics.cashAlertCount == 0
                ? Icons.verified_outlined
                : Icons.warning_amber_rounded,
            color: analytics.cashAlertCount == 0 ? BizColors.emerald : Colors.orange,
            title: analytics.cashAlertCount == 0
                ? 'Cash control looks clean'
                : 'Cash differences need attention',
            value: analytics.cashAlertCount == 0
                ? 'No reported variance'
                : '${analytics.cashAlertCount} shifts • ${_signedMoney(analytics.totalCashVariance)} net variance',
          ),
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withOpacity(.10),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: BizColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: BizColors.navy,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LiveShiftCard extends StatelessWidget {
  const _LiveShiftCard({required this.shift});
  final WorkShift shift;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: BizColors.emerald.withOpacity(.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.sensors_rounded, color: BizColors.emerald),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shift.shopName.isEmpty ? 'Shop' : shift.shopName,
                  style: const TextStyle(
                    color: BizColors.navy,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${shift.workerName} • open since ${_time(shift.openedAt)}',
                  style: const TextStyle(color: BizColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const Pill('LIVE', icon: Icons.circle, color: BizColors.emerald),
        ],
      ),
    );
  }
}

class _BranchLeaderboard extends StatelessWidget {
  const _BranchLeaderboard({required this.rows});
  final List<_PerformanceRow> rows;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            _LeaderboardRow(
              rank: i + 1,
              row: rows[i],
              icon: Icons.storefront_outlined,
              accent: i == 0 ? BizColors.gold : BizColors.blue,
            ),
            if (i != rows.length - 1) const Divider(height: 22),
          ],
        ],
      ),
    );
  }
}

class _WorkerLeaderboard extends StatelessWidget {
  const _WorkerLeaderboard({required this.rows});
  final List<_PerformanceRow> rows;

  @override
  Widget build(BuildContext context) {
    final visible = rows.take(5).toList();
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            _LeaderboardRow(
              rank: i + 1,
              row: visible[i],
              icon: Icons.person_outline_rounded,
              accent: i == 0 ? BizColors.emerald : BizColors.blue,
            ),
            if (i != visible.length - 1) const Divider(height: 22),
          ],
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.rank,
    required this.row,
    required this.icon,
    required this.accent,
  });

  final int rank;
  final _PerformanceRow row;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 28,
          child: Text(
            '#$rank',
            style: TextStyle(
              color: accent,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accent.withOpacity(.09),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: accent, size: 20),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.name,
                style: const TextStyle(
                  color: BizColors.navy,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${row.shifts} shift${row.shifts == 1 ? '' : 's'} • profit \$${row.profit.toStringAsFixed(0)}',
                style: const TextStyle(color: BizColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        Text(
          '\$${row.sales.toStringAsFixed(0)}',
          style: const TextStyle(
            color: BizColors.navy,
            fontWeight: FontWeight.w900,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});
  final ShiftReport report;

  @override
  Widget build(BuildContext context) {
    final balanced = report.cashVariance.abs() < .01;
    final varianceColor = balanced ? BizColors.emerald : Colors.orange;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: BizColors.blue.withOpacity(.09),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.storefront_outlined, color: BizColors.blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.shopName,
                      style: const TextStyle(
                        color: BizColors.navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${report.workerName} • ${_date(report.closedAt)}',
                      style: const TextStyle(color: BizColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Pill(
                balanced ? 'BALANCED' : 'CHECK CASH',
                icon: balanced ? Icons.verified_rounded : Icons.warning_amber_rounded,
                color: varianceColor,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9FC),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(child: _Value(label: 'Sales', value: report.totalSales)),
                Expanded(child: _Value(label: 'Net profit', value: report.netAfterExpenses)),
                Expanded(
                  child: _Value(
                    label: 'Cash variance',
                    value: report.cashVariance,
                    signed: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value({
    required this.label,
    required this.value,
    this.signed = false,
  });

  final String label;
  final double value;
  final bool signed;

  @override
  Widget build(BuildContext context) {
    final prefix = signed && value > 0 ? '+' : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: BizColors.muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '$prefix\$${value.toStringAsFixed(2)}',
          style: const TextStyle(
            color: BizColors.navy,
            fontWeight: FontWeight.w900,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

String _time(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _date(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${date.day} ${months[date.month - 1]} • ${_time(date)}';
}

String _signedMoney(double value) {
  final prefix = value > 0 ? '+' : '';
  return '$prefix\$${value.toStringAsFixed(2)}';
}
