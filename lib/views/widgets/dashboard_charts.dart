import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/order_model.dart';

/// Shared donut chart card showing order counts across [PaymentMethod]s.
class PaymentMixChartCard extends StatelessWidget {
  const PaymentMixChartCard({super.key, required this.paymentCounts});

  final Map<PaymentMethod, int> paymentCounts;

  static Color _colorFor(PaymentMethod method, ThemeData theme) => switch (method) {
    PaymentMethod.mobileWallet => theme.colorScheme.primary,
    PaymentMethod.cashOnPickup => const Color(0xFF2E7186),
    PaymentMethod.cashOnDelivery => const Color(0xFFD49A1A),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = paymentCounts.values.fold<int>(0, (sum, count) => sum + count);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: total == 0
            ? const Text('No orders recorded yet.')
            : Row(
                children: [
                  SizedBox(
                    width: 116,
                    height: 116,
                    child: PieChart(
                      PieChartData(
                        centerSpaceRadius: 30,
                        sectionsSpace: 2,
                        sections: [
                          for (final method in PaymentMethod.values)
                            if ((paymentCounts[method] ?? 0) > 0)
                              PieChartSectionData(
                                value: (paymentCounts[method] ?? 0).toDouble(),
                                color: _colorFor(method, theme),
                                radius: 22,
                                showTitle: false,
                              ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final method in PaymentMethod.values)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _colorFor(method, theme),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    method.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${paymentCounts[method] ?? 0}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Bar chart card for order counts across pipeline stages.
class PipelineBarChartCard extends StatelessWidget {
  const PipelineBarChartCard({super.key, required this.stages});

  final List<({String label, int count, Color color})> stages;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxCount = stages.fold<int>(
      1,
      (max, stage) => stage.count > max ? stage.count : max,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
        child: SizedBox(
          height: 140,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: (maxCount + 1).toDouble(),
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= stages.length) {
                        return const SizedBox.shrink();
                      }
                      final stage = stages[idx];
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '${stage.label} (${stage.count})',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < stages.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: stages[i].count.toDouble(),
                        color: stages[i].color,
                        width: 24,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
