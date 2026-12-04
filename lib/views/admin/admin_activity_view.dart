import 'package:material_ui/material_ui.dart';

import '../../models/admin_audit_log_model.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_list_controls.dart';
import 'widgets/admin_search.dart';

class AdminActivityView extends StatefulWidget {
  const AdminActivityView({required this.logs, super.key});

  final Future<List<AdminAuditLogModel>> logs;

  @override
  State<AdminActivityView> createState() => _AdminActivityViewState();
}

class _AdminActivityViewState extends State<AdminActivityView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminListControls(
          searchLabel: 'Search admin activity...',
          query: _query,
          onQueryChanged: (value) => setState(() => _query = value),
        ),
        Expanded(
          child: AdminAsyncBuilder<List<AdminAuditLogModel>>(
            future: widget.logs,
            builder: (context, logs) {
              final query = _query.trim().toLowerCase();
              final filtered = logs.where((log) {
                return adminSearchMatches(query, [
                  log.action,
                  log.targetName,
                  log.actorEmail,
                  log.details,
                ]);
              }).toList();
              if (filtered.isEmpty) {
                return const Center(child: Text('No matching admin activity.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final log = filtered[index];
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.history),
                      title: Text(_actionLabel(log.action)),
                      subtitle: Text(
                        '${log.targetType}: ${log.targetName}\n'
                        '${log.details}\n'
                        'By ${log.actorEmail.isEmpty ? log.actorUid : log.actorEmail}'
                        ' • ${log.createdAt.toLocal()}',
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  String _actionLabel(String action) {
    final words = action.replaceAll('_', ' ').split(' ');
    if (words.isEmpty) return action;
    return words
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }
}
