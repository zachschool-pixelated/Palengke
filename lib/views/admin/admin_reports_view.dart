import 'package:material_ui/material_ui.dart';

import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_metric_list.dart';

class AdminReportsView extends StatelessWidget {
  const AdminReportsView({required this.summary, super.key});

  final Future<AdminReportSummary> summary;

  @override
  Widget build(BuildContext context) {
    return AdminAsyncBuilder<AdminReportSummary>(
      future: summary,
      builder: (context, report) => AdminMetricList(
        title: 'Order reports',
        footnote: 'Sales are calculated from completed orders. They are order totals, not verified payment settlements.',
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
      ),
    );
  }
}
