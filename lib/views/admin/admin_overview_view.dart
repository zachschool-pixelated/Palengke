import 'package:material_ui/material_ui.dart';

import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';

class AdminOverviewView extends StatelessWidget {
  const AdminOverviewView({required this.summary, super.key});

  final Future<AdminOverviewSummary> summary;

  @override
  Widget build(BuildContext context) {
    return AdminAsyncBuilder<AdminOverviewSummary>(
      future: summary,
      builder: (context, value) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _metricCard(
            context,
            'Pending applications',
            value.pendingApplications,
            Icons.pending_actions,
          ),
          _metricCard(
            context,
            'Active vendors',
            value.activeVendors,
            Icons.storefront_outlined,
          ),
          _metricCard(
            context,
            'Open stalls',
            value.openStalls,
            Icons.storefront_outlined,
          ),
          _metricCard(
            context,
            'Orders today',
            value.ordersToday,
            Icons.receipt_long,
          ),
        ],
      ),
    );
  }

  Widget _metricCard(
    BuildContext context,
    String title,
    int value,
    IconData icon,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: Text(
          '$value',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}
