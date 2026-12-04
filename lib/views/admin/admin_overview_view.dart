import 'package:material_ui/material_ui.dart';

import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_metric_list.dart';

class AdminOverviewView extends StatelessWidget {
  const AdminOverviewView({required this.summary, super.key});

  final Future<AdminOverviewSummary> summary;

  @override
  Widget build(BuildContext context) {
    return AdminAsyncBuilder<AdminOverviewSummary>(
      future: summary,
      builder: (context, value) => AdminMetricList(
        title: 'Marketplace overview',
        items: [
          AdminMetricItem(
            label: 'Pending applications',
            value: '${value.pendingApplications}',
            icon: Icons.pending_actions,
          ),
          AdminMetricItem(
            label: 'Active vendors',
            value: '${value.activeVendors}',
            icon: Icons.storefront_outlined,
          ),
          AdminMetricItem(
            label: 'Open stalls',
            value: '${value.openStalls}',
            icon: Icons.storefront_outlined,
          ),
          AdminMetricItem(
            label: 'Orders today',
            value: '${value.ordersToday}',
            icon: Icons.receipt_long,
          ),
        ],
      ),
    );
  }
}
