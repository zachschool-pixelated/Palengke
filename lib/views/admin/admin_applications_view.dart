import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/vendor_application_model.dart';
import '../../services/firestore_admin_service.dart';
import 'widgets/admin_async_builder.dart';
import 'widgets/admin_list_controls.dart';
import 'widgets/admin_search.dart';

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

  final Map<String, Future<Uint8List?>> _proofDownloads = {};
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
                  application.city,
                  application.barangay,
                  application.status.name,
                ];
                return matchesStatus &&
                    adminSearchMatches(query, searchable);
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
    final isPending =
        application.status == VendorApplicationStatus.pending;
    final isReviewing = _reviewingId == application.id;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              application.stallName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text('${application.applicantName} • ${application.email}'),
            Text(application.phoneNumber),
            Text(
              '${application.section.label} • ${application.marketName}, ${application.barangay}, ${application.city}',
            ),
            const SizedBox(height: 8),
            Text(application.businessDescription),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _proofPreview('Applicant ID', application.idProofPath),
                _proofPreview(
                  'Stall authorization',
                  application.stallProofPath,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Status: ${application.status.name}'
              '${application.reviewNote?.isNotEmpty == true ? ' • ${application.reviewNote}' : ''}',
            ),
            if (isPending)
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: isReviewing
                        ? null
                        : () => _review(application, approve: true),
                    icon: isReviewing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: const Text('Approve'),
                  ),
                  TextButton.icon(
                    onPressed: isReviewing
                        ? null
                        : () => _review(application, approve: false),
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _proofPreview(String title, String path) {
    final future = _proofDownloads.putIfAbsent(
      path,
      () => context.read<FirestoreAdminService>().downloadApplicationProof(
        path,
      ),
    );
    return SizedBox(
      width: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title),
          const SizedBox(height: 4),
          SizedBox(
            height: 110,
            width: 140,
            child: FutureBuilder<Uint8List?>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Icon(Icons.broken_image_outlined),
                  );
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );
                }
                final bytes = snapshot.data;
                return bytes == null
                    ? const Center(
                        child: Icon(Icons.broken_image_outlined),
                      )
                    : Image.memory(
                        bytes,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Center(
                              child: Icon(Icons.broken_image_outlined),
                            ),
                      );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _review(
    VendorApplicationModel application, {
    required bool approve,
  }) async {
    final noteController = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(approve ? 'Approve application' : 'Reject application'),
        content: TextField(
          controller: noteController,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: approve ? 'Admin note (optional)' : 'Reason for rejection',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, noteController.text),
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
