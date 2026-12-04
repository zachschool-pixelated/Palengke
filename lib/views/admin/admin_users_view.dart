import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_list_controls.dart';
import 'widgets/admin_search.dart';

class AdminUsersView extends StatefulWidget {
  const AdminUsersView({
    required this.users,
    required this.onChanged,
    super.key,
  });

  final Future<List<Map<String, dynamic>>> users;
  final VoidCallback onChanged;

  @override
  State<AdminUsersView> createState() => _AdminUsersViewState();
}

class _AdminUsersViewState extends State<AdminUsersView> {
  static const _statuses = {
    'all': 'All accounts',
    'active': 'Active',
    'suspended': 'Suspended',
  };

  String _query = '';
  String _status = 'all';
  String? _updatingUid;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminListControls(
          searchLabel: 'Search users...',
          query: _query,
          onQueryChanged: (value) => setState(() => _query = value),
          filterLabel: 'Account status',
          filterValue: _status,
          filterOptions: _statuses,
          onFilterChanged: (value) {
            if (value != null) setState(() => _status = value);
          },
        ),
        Expanded(
          child: AdminAsyncBuilder<List<Map<String, dynamic>>>(
            future: widget.users,
            builder: (context, users) {
              final query = _query.trim().toLowerCase();
              final filtered = users.where((user) {
                final email = user['email'] as String? ?? '';
                final name = user['displayName'] as String? ?? email;
                final role = user['role'] as String? ?? 'buyer';
                final isSuspended = user['accountStatus'] == 'suspended';
                final matchesStatus = _status == 'all' ||
                    (_status == 'suspended' && isSuspended) ||
                    (_status == 'active' && !isSuspended);
                final searchable = [
                  name,
                  email,
                  role,
                  user['uid'] as String? ?? '',
                ];
                return matchesStatus &&
                    adminSearchMatches(query, searchable);
              }).toList();
              if (filtered.isEmpty) {
                return const Center(child: Text('No matching user accounts.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: filtered.length,
                itemBuilder: (context, index) => _userCard(filtered[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _userCard(Map<String, dynamic> user) {
    final uid = user['uid'] as String;
    final email = user['email'] as String? ?? 'No email';
    final name = user['displayName'] as String? ?? email;
    final role = user['role'] as String? ?? 'buyer';
    final isSuspended = user['accountStatus'] == 'suspended';
    final isCurrentUser = FirebaseAuth.instance.currentUser?.uid == uid;
    final isUpdating = _updatingUid == uid;
    return Card(
      child: ListTile(
        title: Text(name),
        subtitle: Text(
          '$email • $role • ${isSuspended ? 'Suspended' : 'Active'}',
        ),
        trailing: isUpdating
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : IconButton(
                tooltip: isSuspended ? 'Restore access' : 'Suspend access',
                icon: Icon(isSuspended ? Icons.lock_open : Icons.block),
                onPressed: isCurrentUser && !isSuspended
                    ? null
                    : () => _confirmAccountChange(
                        uid: uid,
                        targetName: name,
                        suspended: !isSuspended,
                      ),
              ),
      ),
    );
  }

  Future<void> _confirmAccountChange({
    required String uid,
    required String targetName,
    required bool suspended,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(suspended ? 'Suspend account?' : 'Restore account?'),
        content: Text(
          suspended
              ? 'This will prevent $targetName from using the app.'
              : 'This will restore $targetName’s access to the app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(suspended ? 'Suspend' : 'Restore'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    setState(() => _updatingUid = uid);
    try {
      await context.read<FirestoreAdminService>().setUserSuspended(
        uid,
        targetName: targetName,
        suspended: suspended,
      );
      if (mounted) {
        widget.onChanged();
        _showMessage(suspended ? 'Account suspended.' : 'Account restored.');
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not update account access.');
      }
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _updatingUid = null);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
