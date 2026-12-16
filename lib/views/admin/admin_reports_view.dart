import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/firestore_admin_service.dart';
import '../widgets/dashboard_charts.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_metric_list.dart';

class AdminReportsView extends StatelessWidget {
  const AdminReportsView({required this.summary, super.key});

  final Future<AdminReportSummary> summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AdminAsyncBuilder<AdminReportSummary>(
      future: summary,
      builder: (context, report) => AdminMetricList(
        title: 'Order reports',
        footnote:
            'Sales are calculated from completed orders. They are order totals, not verified payment settlements.',
        items: [
          AdminMetricItem(
            label: 'Total orders',
            value: '${report.orderCount}',
            icon: Icons.receipt,
          ),
          AdminMetricItem(
            label: 'Awaiting completion',
            value: '${report.pendingOrders}',
            icon: Icons.pending_actions,
          ),
          AdminMetricItem(
            label: 'Completed orders',
            value: '${report.completedOrders}',
            icon: Icons.task_alt,
          ),
          AdminMetricItem(
            label: 'Completed order value',
            value: '₱${report.completedSales.toStringAsFixed(2)}',
            icon: Icons.payments_outlined,
          ),
        ],
        extraSections: [
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            centerSpaceRadius: 30,
                            sectionsSpace: 2,
                            sections: report.orderCount == 0
                                ? [
                                    PieChartSectionData(
                                      value: 1,
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      radius: 14,
                                      showTitle: false,
                                    ),
                                  ]
                                : [
                                    PieChartSectionData(
                                      value: report.completedOrders.toDouble(),
                                      color: theme.colorScheme.primary,
                                      radius: 14,
                                      showTitle: false,
                                    ),
                                    PieChartSectionData(
                                      value: report.pendingOrders.toDouble(),
                                      color: const Color(0xFFD49A1A),
                                      radius: 14,
                                      showTitle: false,
                                    ),
                                  ],
                          ),
                        ),
                        Text(
                          '${(report.completionRate * 100).round()}%',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Completion rate',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${report.completedOrders} completed • ${report.pendingOrders} awaiting',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Platform service fees: ₱${report.serviceFeeRevenue.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (report.paymentCounts.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Payment methods',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            PaymentMixChartCard(paymentCounts: report.paymentCounts),
          ],
          if (report.topStalls.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Top stalls (completed sales)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final stall in report.topStalls)
                    ListTile(
                      dense: true,
                      title: Text(
                        stall.stallName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${stall.orderCount} ${stall.orderCount == 1 ? 'order' : 'orders'}',
                      ),
                      trailing: Text(
                        '₱${stall.sales.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
