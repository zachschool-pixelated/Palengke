import 'package:material_ui/material_ui.dart';

import '../../models/stall_model.dart';
import '../../models/vendor_application_model.dart';
import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_metric_list.dart';
import 'widgets/application_status_chip.dart';

class AdminOverviewView extends StatelessWidget {
  const AdminOverviewView({
    required this.summary,
    required this.applications,
    required this.stalls,
    required this.onSectionSelected,
    super.key,
  });

  final Future<AdminOverviewSummary> summary;
  final Future<List<VendorApplicationModel>> applications;
  final Future<List<StallModel>> stalls;
  final ValueChanged<int> onSectionSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
        extraSections: [
          const SizedBox(height: 16),
          _SectionHeader(
            title: 'Recent applications',
            onSeeAll: () => onSectionSelected(1),
          ),
          const SizedBox(height: 6),
          FutureBuilder<List<VendorApplicationModel>>(
            future: applications,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: LinearProgressIndicator(),
                  ),
                );
              }
              final recent = snapshot.data!.take(5).toList();
              if (recent.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('No vendor applications yet.'),
                  ),
                );
              }
              return Card(
                child: Column(
                  children: [
                    for (final app in recent)
                      ListTile(
                        dense: true,
                        onTap: () => onSectionSelected(1),
                        title: Text(
                          app.applicantName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text('${app.stallName} • ${app.marketName}'),
                        trailing: ApplicationStatusChip(status: app.status),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          _SectionHeader(
            title: 'Market stalls',
            onSeeAll: () => onSectionSelected(3),
          ),
          const SizedBox(height: 6),
          FutureBuilder<List<StallModel>>(
            future: stalls,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: LinearProgressIndicator(),
                  ),
                );
              }
              final preview = snapshot.data!.take(5).toList();
              if (preview.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('No market stalls yet.'),
                  ),
                );
              }
              return Card(
                child: Column(
                  children: [
                    for (final stall in preview)
                      ListTile(
                        dense: true,
                        onTap: () => onSectionSelected(3),
                        title: Text(
                          stall.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(stall.marketName),
                        trailing: Chip(
                          label: Text(stall.isOpen ? 'Open' : 'Closed'),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: stall.isOpen
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.errorContainer,
                          labelStyle: TextStyle(
                            color: stall.isOpen
                                ? theme.colorScheme.onPrimaryContainer
                                : theme.colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onSeeAll});

  final String title;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        TextButton(onPressed: onSeeAll, child: const Text('See all')),
      ],
    );
  }
}
