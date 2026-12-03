import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../models/stall_model.dart';
import '../../models/vendor_application_model.dart';
import '../../services/firebase_auth_service.dart';
import '../../services/firestore_admin_service.dart';

class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key});

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  int _selectedIndex = 0;
  late Future<AuthDestination> _authorization;
  late Future<List<VendorApplicationModel>> _applications;
  late Future<List<Map<String, dynamic>>> _users;
  late Future<List<StallModel>> _stalls;
  late Future<AdminReportSummary> _reports;

  @override
  void initState() {
    super.initState();
    _authorization = _authorizeAndLoad();
  }

  Future<AuthDestination> _authorizeAndLoad() {
    final auth = context.read<AuthGateway>();
    final service = context.read<FirestoreAdminService>();
    return auth.getDestination().then((destination) {
      if (destination == AuthDestination.admin) {
        _loadDashboardData(service);
      }
      return destination;
    });
  }

  void _loadDashboardData(FirestoreAdminService service) {
    _applications = service.getApplications();
    _users = service.getUsers();
    _stalls = service.getStalls();
    _reports = service.getReportSummary();
  }

  void _refresh() {
    setState(() {
      _authorization = _authorizeAndLoad();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AuthDestination>(
      future: _authorization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _stateScaffold(
            'Could not verify admin access: ${snapshot.error}',
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return _stateScaffold(null, loading: true);
        }
        if (snapshot.data != AuthDestination.admin) {
          return _stateScaffold('Admin access is required for this page.');
        }
        return _buildDashboard();
      },
    );
  }

  Widget _stateScaffold(String? message, {bool loading = false}) {
    return Scaffold(
      appBar: AppBar(title: const Text('PalengkeGo Admin')),
      body: Center(
        child: loading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(message ?? 'Admin access is required.'),
              ),
      ),
    );
  }

  Widget _buildDashboard() {
    final titles = ['Applications', 'Users', 'Stalls', 'Reports'];
    final pages = [
      _applicationsPage(),
      _usersPage(),
      _stallsPage(),
      _reportsPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Admin • ${titles[_selectedIndex]}'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            label: 'Applications',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Users',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            label: 'Stalls',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
        ],
      ),
    );
  }

  Widget _applicationsPage() {
    return _futureList<VendorApplicationModel>(
      future: _applications,
      emptyMessage: 'No vendor applications yet.',
      builder: (applications) => ListView(
        padding: const EdgeInsets.all(12),
        children: applications.map(_applicationCard).toList(),
      ),
    );
  }

  Widget _applicationCard(VendorApplicationModel application) {
    final isPending =
        application.status == VendorApplicationStatus.pending;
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
                    onPressed: () => _review(application, approve: true),
                    icon: const Icon(Icons.check),
                    label: const Text('Approve'),
                  ),
                  TextButton.icon(
                    onPressed: () => _review(application, approve: false),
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
              future: context
                  .read<FirestoreAdminService>()
                  .downloadApplicationProof(path),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Icon(Icons.broken_image_outlined));
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );
                }
                final bytes = snapshot.data;
                return bytes == null
                    ? const Center(child: Icon(Icons.broken_image_outlined))
                    : Image.memory(bytes, fit: BoxFit.cover);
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
    if (!mounted || note == null || (!approve && note.trim().isEmpty)) return;

    try {
      final service = context.read<FirestoreAdminService>();
      await service.reviewApplication(
        application,
        approve: approve,
        note: note,
      );
      if (mounted) {
        setState(() => _loadDashboardData(service));
        _showMessage(approve ? 'Vendor approved.' : 'Application rejected.');
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not update the application.');
      }
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Widget _usersPage() {
    return _futureList<Map<String, dynamic>>(
      future: _users,
      emptyMessage: 'No registered user profiles found.',
      builder: (users) => ListView(
        padding: const EdgeInsets.all(12),
        children: users.map(_userCard).toList(),
      ),
    );
  }

  Widget _userCard(Map<String, dynamic> user) {
    final uid = user['uid'] as String;
    final isSuspended = user['accountStatus'] == 'suspended';
    final isCurrentUser = FirebaseAuth.instance.currentUser?.uid == uid;
    final email = user['email'] as String? ?? 'No email';
    return Card(
      child: ListTile(
        title: Text(user['displayName'] as String? ?? email),
        subtitle: Text(
          '$email • ${user['role'] ?? 'buyer'} • ${isSuspended ? 'Suspended' : 'Active'}',
        ),
        trailing: IconButton(
          tooltip: isSuspended ? 'Restore access' : 'Suspend access',
          icon: Icon(isSuspended ? Icons.lock_open : Icons.block),
          onPressed: isCurrentUser && !isSuspended
              ? null
              : () => _setSuspended(uid, suspended: !isSuspended),
        ),
      ),
    );
  }

  Future<void> _setSuspended(
    String uid, {
    required bool suspended,
  }) async {
    try {
      final service = context.read<FirestoreAdminService>();
      await service.setUserSuspended(
        uid,
        suspended: suspended,
      );
      if (mounted) {
        setState(() => _loadDashboardData(service));
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not update account access.');
      }
    }
  }

  Widget _stallsPage() {
    return _futureList<StallModel>(
      future: _stalls,
      emptyMessage: 'No stalls have been approved yet.',
      builder: (stalls) => ListView(
        padding: const EdgeInsets.all(12),
        children: stalls.map(_stallCard).toList(),
      ),
    );
  }

  Widget _stallCard(StallModel stall) {
    return Card(
      child: SwitchListTile(
        title: Text(stall.name),
        subtitle: Text(
          '${stall.marketName} • ${stall.section.label} • ${stall.city}',
        ),
        value: stall.isOpen,
        onChanged: (value) => _setStallOpen(stall.id, value),
      ),
    );
  }

  Future<void> _setStallOpen(String stallId, bool isOpen) async {
    try {
      final service = context.read<FirestoreAdminService>();
      await service.setStallOpen(
        stallId,
        isOpen: isOpen,
      );
      if (mounted) {
        setState(() => _loadDashboardData(service));
      }
    } on FirebaseException catch (error) {
      if (mounted) _showMessage(error.message ?? 'Could not update stall.');
    }
  }

  Widget _reportsPage() {
    return FutureBuilder<AdminReportSummary>(
      future: _reports,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _errorState(snapshot.error);
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final report = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _metricCard('Total orders', '${report.orderCount}', Icons.receipt),
            _metricCard(
              'Awaiting completion',
              '${report.pendingOrders}',
              Icons.pending_actions,
            ),
            _metricCard(
              'Completed orders',
              '${report.completedOrders}',
              Icons.task_alt,
            ),
            _metricCard(
              'Completed order value',
              '₱${report.completedSales.toStringAsFixed(2)}',
              Icons.payments_outlined,
            ),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Sales are calculated from completed orders. They are order totals, not verified payment settlements.',
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _metricCard(String title, String value, IconData icon) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: Text(
          value,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }

  Widget _futureList<T>({
    required Future<List<T>> future,
    required String emptyMessage,
    required Widget Function(List<T>) builder,
  }) {
    return FutureBuilder<List<T>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _errorState(snapshot.error);
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final values = snapshot.data ?? const [];
        return values.isEmpty
            ? Center(child: Text(emptyMessage))
            : builder(values);
      },
    );
  }

  Widget _errorState(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Could not load data: $error'),
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await context.read<AuthGateway>().signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (_) => false,
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) _showMessage(error.message ?? 'Could not sign out.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

