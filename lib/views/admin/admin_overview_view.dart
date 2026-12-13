import 'package:material_ui/material_ui.dart';

import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_metric_list.dart';

class AdminOverviewView extends StatelessWidget {
  const AdminOverviewView({
    required this.summary,
    required this.onSectionSelected,
    super.key,
  });

  final Future<AdminOverviewSummary> summary;
  final ValueChanged<int> onSectionSelected;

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
            onTap: () => onSectionSelected(1),
          ),
          AdminMetricItem(
            label: 'Active vendors',
            value: '${value.activeVendors}',
            icon: Icons.storefront_outlined,
            onTap: () => onSectionSelected(2),
          ),
          AdminMetricItem(
            label: 'Open stalls',
            value: '${value.openStalls}',
            icon: Icons.storefront_outlined,
            onTap: () => onSectionSelected(3),
          ),
          AdminMetricItem(
            label: 'Orders today',
            value: '${value.ordersToday}',
            icon: Icons.receipt_long,
            onTap: () => onSectionSelected(4),
          ),
        ],
      ),
    );
  }
}
