import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/stall_model.dart';
import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_list_controls.dart';
import 'widgets/admin_search.dart';

class AdminStallsView extends StatefulWidget {
  const AdminStallsView({
    required this.stalls,
    required this.onChanged,
    super.key,
  });

  final Future<List<StallModel>> stalls;
  final VoidCallback onChanged;

  @override
  State<AdminStallsView> createState() => _AdminStallsViewState();
}

class _AdminStallsViewState extends State<AdminStallsView> {
  static const _statuses = {
    'all': 'All stalls',
    'open': 'Open',
    'closed': 'Closed',
  };

  String _query = '';
  String _status = 'all';
  String? _updatingId;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminListControls(
          searchLabel: 'Search stalls...',
          query: _query,
          onQueryChanged: (value) => setState(() => _query = value),
          filterLabel: 'Stall status',
          filterValue: _status,
          filterOptions: _statuses,
          onFilterChanged: (value) {
            if (value != null) setState(() => _status = value);
          },
        ),
        Expanded(
          child: AdminAsyncBuilder<List<StallModel>>(
            future: widget.stalls,
            builder: (context, stalls) {
              final query = _query.trim().toLowerCase();
              final filtered = stalls.where((stall) {
                final matchesStatus = _status == 'all' ||
                    (_status == 'open' && stall.isOpen) ||
                    (_status == 'closed' && !stall.isOpen);
                final searchable = [
                  stall.name,
                  stall.marketName,
                  stall.city,
                  stall.barangay,
                  stall.section.label,
                ];
                return matchesStatus &&
                    adminSearchMatches(query, searchable);
              }).toList();
              if (filtered.isEmpty) {
                return const Center(child: Text('No matching stalls.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: filtered.length,
                itemBuilder: (context, index) => _stallCard(filtered[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _stallCard(StallModel stall) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isUpdating = _updatingId == stall.id;
    final address = _formatAddress(stall);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stall.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            stall.section.label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          if (stall.isPriorityFeatured)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF8E1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFF5C84C),
                                ),
                              ),
                              child: const Text(
                                'Featured',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF8A6100),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _statusChip(theme, stall.isOpen),
              ],
            ),
            const Divider(height: 20),
            _infoRow(Icons.storefront_outlined, 'Market', stall.marketName),
            if (address.isNotEmpty) ...[
              const SizedBox(height: 6),
              _infoRow(Icons.location_on_outlined, 'Address', address),
            ],
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    stall.isOpen
                        ? 'Accepting orders'
                        : 'Closed for orders',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: stall.isOpen
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
                if (isUpdating)
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                Switch(
                  value: stall.isOpen,
                  onChanged: isUpdating
                      ? null
                      : (isOpen) => _setStallOpen(stall, isOpen),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(ThemeData theme, bool isOpen) {
    final colors = theme.colorScheme;
    return Chip(
      label: Text(isOpen ? 'Open' : 'Closed'),
      visualDensity: VisualDensity.compact,
      backgroundColor: isOpen
          ? colors.primaryContainer
          : colors.errorContainer,
      side: BorderSide(
        color: (isOpen ? colors.primary : colors.error).withValues(alpha: 0.3),
      ),
      labelStyle: TextStyle(
        color: isOpen ? colors.onPrimaryContainer : colors.onErrorContainer,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: colors.onSurfaceVariant),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
      ],
    );
  }

  String _formatAddress(StallModel stall) {
    return [
      stall.barangay,
      stall.city,
      stall.province,
      stall.region,
    ].where((part) => part.trim().isNotEmpty).join(', ');
  }

  Future<void> _setStallOpen(StallModel stall, bool isOpen) async {
    setState(() => _updatingId = stall.id);
    try {
      await context.read<FirestoreAdminService>().setStallOpen(
        stall.id,
        targetName: stall.name,
        isOpen: isOpen,
      );
      if (mounted) {
        widget.onChanged();
        _showMessage(isOpen ? 'Stall opened.' : 'Stall closed.');
      }
    } on FirebaseException catch (error) {
      if (mounted) _showMessage(error.message ?? 'Could not update stall.');
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _updatingId = null);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
