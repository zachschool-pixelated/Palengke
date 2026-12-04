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
    final isUpdating = _updatingId == stall.id;
    return Card(
      child: SwitchListTile(
        title: Text(stall.name),
        subtitle: Text(
          '${stall.marketName} • ${stall.section.label} • ${stall.city}',
        ),
        value: stall.isOpen,
        onChanged: isUpdating
            ? null
            : (isOpen) => _setStallOpen(stall, isOpen),
        secondary: isUpdating
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : null,
      ),
    );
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
