import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../models/admin_audit_log_model.dart';
import '../../models/stall_model.dart';
import '../../models/vendor_application_model.dart';
import '../../services/firebase_auth_service.dart';
import '../../services/firestore_admin_service.dart';
import '../widgets/floating_pill_nav_bar.dart';
import 'admin_activity_view.dart';
import 'admin_applications_view.dart';
import 'admin_overview_view.dart';
import 'admin_reports_view.dart';
import 'admin_stalls_view.dart';
import 'admin_users_view.dart';

class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key});

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  static const _titles = [
    'Overview',
    'Applications',
    'Users',
    'Stalls',
    'Reports',
    'Activity',
  ];

  int _selectedIndex = 0;
  late Future<AuthDestination> _authorization;
  late Future<AdminOverviewSummary> _overview;
  late Future<List<VendorApplicationModel>> _applications;
  late Future<List<Map<String, dynamic>>> _users;
  late Future<List<StallModel>> _stalls;
  late Future<AdminReportSummary> _reports;
  late Future<List<AdminAuditLogModel>> _activity;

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
    _overview = service.getOverviewSummary();
    _applications = service.getApplications();
    _users = service.getUsers();
    _stalls = service.getStalls();
    _reports = service.getReportSummary();
    _activity = service.getAdminAuditLogs();
  }

  void _refresh() {
    setState(() {
      _authorization = _authorizeAndLoad();
    });
  }

  void _refreshData() {
    final service = context.read<FirestoreAdminService>();
    setState(() => _loadDashboardData(service));
  }

  void _selectSection(int index) {
    setState(() => _selectedIndex = index);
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
    final pages = [
      AdminOverviewView(
        summary: _overview,
        applications: _applications,
        stalls: _stalls,
        onSectionSelected: _selectSection,
      ),
      AdminApplicationsView(
        applications: _applications,
        onChanged: _refreshData,
      ),
      AdminUsersView(users: _users, onChanged: _refreshData),
      AdminStallsView(stalls: _stalls, onChanged: _refreshData),
      AdminReportsView(summary: _reports),
      AdminActivityView(logs: _activity),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Admin • ${_titles[_selectedIndex]}'),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: FloatingPillNavBar(
        currentIndex: _selectedIndex,
        items: const [
          FloatingPillNavItem(
            icon: Icons.dashboard_outlined,
            selectedIcon: Icons.dashboard,
            label: 'Home',
          ),
          FloatingPillNavItem(
            icon: Icons.fact_check_outlined,
            selectedIcon: Icons.fact_check,
            label: 'Apps',
          ),
          FloatingPillNavItem(
            icon: Icons.people_outline,
            selectedIcon: Icons.people,
            label: 'Users',
          ),
          FloatingPillNavItem(
            icon: Icons.storefront_outlined,
            selectedIcon: Icons.storefront,
            label: 'Stalls',
          ),
          FloatingPillNavItem(
            icon: Icons.bar_chart_outlined,
            selectedIcon: Icons.bar_chart,
            label: 'Reports',
          ),
          FloatingPillNavItem(
            icon: Icons.history,
            selectedIcon: Icons.history,
            label: 'Activity',
          ),
        ],
        onTap: _selectSection,
      ),
    );
  }
}
