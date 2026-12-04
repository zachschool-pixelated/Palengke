import 'package:material_ui/material_ui.dart';

import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';

class AdminReportsView extends StatelessWidget {
  const AdminReportsView({required this.summary, super.key});

  final Future<AdminReportSummary> summary;

  @override
  Widget build(BuildContext context) {
    return AdminAsyncBuilder<AdminReportSummary>(
      future: summary,
      builder: (context, report) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _metricCard(
            context,
            'Total orders',
            '${report.orderCount}',
            Icons.receipt,
          ),
          _metricCard(
            context,
            'Awaiting completion',
            '${report.pendingOrders}',
            Icons.pending_actions,
          ),
          _metricCard(
            context,
            'Completed orders',
            '${report.completedOrders}',
            Icons.task_alt,
          ),
          _metricCard(
            context,
            'Completed order value',
            '₱${report.completedSales.toStringAsFixed(2)}',
            Icons.payments_outlined,
          ),
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Sales are calculated from completed orders. They are order totals, not verified payment settlements.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: Text(
          value,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}
