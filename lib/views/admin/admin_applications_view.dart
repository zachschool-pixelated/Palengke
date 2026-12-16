import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/vendor_application_model.dart';
import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_list_controls.dart';
import 'widgets/admin_search.dart';
import 'widgets/application_status_chip.dart';

class AdminApplicationsView extends StatefulWidget {
  const AdminApplicationsView({
    required this.applications,
    required this.onChanged,
    super.key,
  });

  final Future<List<VendorApplicationModel>> applications;
  final VoidCallback onChanged;

  @override
  State<AdminApplicationsView> createState() => _AdminApplicationsViewState();
}

class _AdminApplicationsViewState extends State<AdminApplicationsView> {
  static const _statuses = {
    'all': 'All statuses',
    'pending': 'Pending',
    'approved': 'Approved',
    'rejected': 'Rejected',
  };

  String _query = '';
  String _status = 'all';
  String? _reviewingId;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminListControls(
          searchLabel: 'Search applications...',
          query: _query,
          onQueryChanged: (value) => setState(() => _query = value),
          filterLabel: 'Application status',
          filterValue: _status,
          filterOptions: _statuses,
          onFilterChanged: (value) {
            if (value != null) setState(() => _status = value);
          },
        ),
        Expanded(
          child: AdminAsyncBuilder<List<VendorApplicationModel>>(
            future: widget.applications,
            builder: (context, applications) {
              final query = _query.trim().toLowerCase();
              final filtered = applications.where((application) {
                final matchesStatus =
                    _status == 'all' || application.status.name == _status;
                final searchable = [
                  application.stallName,
                  application.applicantName,
                  application.email,
                  application.phoneNumber,
                  application.marketName,
                  application.region,
                  application.province,
                  application.city,
                  application.barangay,
                  application.status.name,
                ];
                return matchesStatus && adminSearchMatches(query, searchable);
              }).toList();
              if (filtered.isEmpty) {
                return const Center(
                  child: Text('No matching vendor applications.'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: filtered.length,
                itemBuilder: (context, index) =>
                    _applicationCard(filtered[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _applicationCard(VendorApplicationModel application) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isPending = application.status == VendorApplicationStatus.pending;
    final isReviewing = _reviewingId == application.id;
    final reviewNote = application.reviewNote?.trim() ?? '';
    final address = _formatAddress(application);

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
                        application.stallName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${application.section.label} • Submitted ${_formatDate(application.submittedAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ApplicationStatusChip(status: application.status),
              ],
            ),
            const Divider(height: 20),
            _infoRow(
              Icons.person_outline,
              'Applicant',
              application.applicantName,
            ),
            const SizedBox(height: 6),
            _infoRow(Icons.mail_outline, 'Email', application.email),
            const SizedBox(height: 6),
            _infoRow(Icons.phone_outlined, 'Phone', application.phoneNumber),
            const SizedBox(height: 6),
            _infoRow(
              Icons.storefront_outlined,
              'Market',
              application.marketName,
            ),
            if (address.isNotEmpty) ...[
              const SizedBox(height: 6),
              _infoRow(Icons.location_on_outlined, 'Address', address),
            ],
            if (application.businessDescription.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Business description',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      application.businessDescription.trim(),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
            if (reviewNote.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Review note',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(reviewNote, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
            if (isPending) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFF5C84C).withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: Color(0xFF8A6100),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Verify the applicant’s government ID and stall authorization outside the app before approving.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF6B4B00),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isReviewing
                          ? null
                          : () => _review(application, approve: false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.error,
                        side: BorderSide(
                          color: colors.error.withValues(alpha: 0.5),
                        ),
                      ),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isReviewing
                          ? null
                          : () => _review(application, approve: true),
                      icon: isReviewing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check, size: 18),
                      label: const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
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
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }

  String _formatAddress(VendorApplicationModel application) {
    return [
      application.barangay,
      application.city,
      application.province,
      application.region,
    ].where((part) => part.trim().isNotEmpty).join(', ');
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = date.toLocal();
    return '${months[local.month - 1]} ${local.day}, ${local.year}';
  }

  Future<void> _review(
    VendorApplicationModel application, {
    required bool approve,
  }) async {
    final noteController = TextEditingController();
    var documentsVerifiedManually = false;
    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(approve ? 'Approve application' : 'Reject application'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (approve)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: documentsVerifiedManually,
                  onChanged: (value) => setDialogState(
                    () => documentsVerifiedManually = value ?? false,
                  ),
                  title: const Text(
                    'I verified the applicant’s ID and market authorization outside the app.',
                  ),
                ),
              TextField(
                controller: noteController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: approve
                      ? 'Admin note (optional)'
                      : 'Reason for rejection',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: !approve || documentsVerifiedManually
                  ? () => Navigator.pop(dialogContext, noteController.text)
                  : null,
              child: Text(approve ? 'Approve' : 'Reject'),
            ),
          ],
        ),
      ),
    );
    noteController.dispose();
    if (!mounted || note == null) return;
    if (!approve && note.trim().isEmpty) {
      _showMessage('Enter a reason before rejecting the application.');
      return;
    }

    setState(() => _reviewingId = application.id);
    try {
      await context.read<FirestoreAdminService>().reviewApplication(
        application,
        approve: approve,
        note: note,
        documentsVerifiedManually: documentsVerifiedManually,
      );
      if (mounted) {
        widget.onChanged();
        _showMessage(approve ? 'Vendor approved.' : 'Application rejected.');
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not update the application.');
      }
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _reviewingId = null);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
