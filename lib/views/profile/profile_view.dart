import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../models/stall_model.dart';
import '../../services/firebase_auth_service.dart';
import '../../services/stall_image_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/floating_pill_nav_bar.dart';
import '../widgets/market_section_badge.dart';
import '../widgets/sign_out_action.dart';

/// Role-based profile screen displaying account details and role-specific shortcuts.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  late Future<_ProfileData> _profileFuture;
  bool _isUpdatingProfile = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<void> _editDisplayName(_ProfileData current) async {
    final controller = TextEditingController(text: current.displayName);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Display Name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full Name'),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () =>
                      Navigator.pop(dialogContext, controller.text.trim()),
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    controller.dispose();
    if (newName == null || newName.isEmpty || !mounted) return;

    setState(() => _isUpdatingProfile = true);
    try {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.currentUser?.updateDisplayName(newName);
        if (current.userId.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(current.userId)
              .set({'displayName': newName}, SetOptions(merge: true));
        }
      }
      if (mounted) {
        setState(() {
          _profileFuture = Future.value(
            _ProfileData(
              destination: current.destination,
              userId: current.userId,
              displayName: newName,
              email: current.email,
              photoUrl: current.photoUrl,
              vendorStall: current.vendorStall,
            ),
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Display name updated.')),
        );
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Could not update name.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingProfile = false);
    }
  }

  Future<void> _toggleVendorStallOpen(_ProfileData current, bool isOpen) async {
    final stall = current.vendorStall;
    if (stall == null || _isUpdatingProfile) return;

    setState(() => _isUpdatingProfile = true);
    try {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('stalls')
            .doc(stall.id)
            .update({'isOpen': isOpen});
      }
      if (mounted) {
        final updatedStall = StallModel(
          id: stall.id,
          vendorId: stall.vendorId,
          name: stall.name,
          marketName: stall.marketName,
          barangay: stall.barangay,
          city: stall.city,
          section: stall.section,
          isOpen: isOpen,
          isPriorityFeatured: stall.isPriorityFeatured,
          imageUrl: stall.imageUrl,
          imageAssetPath: stall.imageAssetPath,
        );
        setState(() {
          _profileFuture = Future.value(
            _ProfileData(
              destination: current.destination,
              userId: current.userId,
              displayName: current.displayName,
              email: current.email,
              photoUrl: current.photoUrl,
              vendorStall: updatedStall,
            ),
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isOpen ? 'Stall is now Open.' : 'Stall is now Closed.',
            ),
          ),
        );
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message ?? 'Could not update stall status.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingProfile = false);
    }
  }

  Future<_ProfileData> _loadProfile() async {
    final authGateway = context.read<AuthGateway>();
    final destination = await authGateway.getDestination();
    final userId = authGateway.currentUserId ?? '';

    String displayName = '';
    String email = '';
    String? photoUrl;

    if (Firebase.apps.isNotEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      displayName = user?.displayName ?? '';
      email = user?.email ?? '';
      photoUrl = user?.photoURL;

      if (userId.isNotEmpty) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .get();
          final data = doc.data();
          if (data != null) {
            if (displayName.isEmpty) {
              displayName = (data['displayName'] as String?) ?? '';
            }
            if (email.isEmpty) {
              email = (data['email'] as String?) ?? '';
            }
          }
        } on FirebaseException {
          // Keep FirebaseAuth fallback fields if Firestore read fails.
        }
      }
    }

    StallModel? vendorStall;
    if (destination == AuthDestination.vendor && mounted) {
      final stallId = await authGateway.getVendorStallId();
      if (stallId != null && stallId.isNotEmpty && mounted) {
        try {
          vendorStall = await context.read<StallImageService>().getOwnedStall(
            stallId,
          );
        } on Object {
          // Display basic vendor profile even if stall lookup fails.
        }
      }
    }

    return _ProfileData(
      destination: destination,
      userId: userId,
      displayName: displayName,
      email: email,
      photoUrl: photoUrl,
      vendorStall: vendorStall,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ProfileData>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: const BrandedAppBarTitle(title: 'Profile')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data ??
            const _ProfileData(
              destination: AuthDestination.buyer,
              userId: '',
              displayName: '',
              email: '',
            );

        return Scaffold(
          appBar: AppBar(
            title: const BrandedAppBarTitle(title: 'My Profile'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _ProfileHeaderCard(
                data: data,
                onEditName: _isUpdatingProfile
                    ? null
                    : () => _editDisplayName(data),
              ),
              const SizedBox(height: 14),
              _RoleDetailsSection(
                data: data,
                onToggleStallOpen: _isUpdatingProfile
                    ? null
                    : (isOpen) => _toggleVendorStallOpen(data, isOpen),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () => confirmAndSignOut(context),
                icon: const Icon(Icons.logout),
                label: const Text('Sign Out'),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(
            context,
            data.destination,
          ),
        );
      },
    );
  }

  Widget _buildBottomNav(
    BuildContext context,
    AuthDestination destination,
  ) {
    switch (destination) {
      case AuthDestination.buyer:
        return const BuyerFloatingNavBar(currentIndex: 3);
      case AuthDestination.vendor:
        return const VendorFloatingNavBar(currentIndex: 3);
      case AuthDestination.admin:
        return FloatingPillNavBar(
          currentIndex: 1,
          items: const [
            FloatingPillNavItem(
              icon: Icons.dashboard_outlined,
              selectedIcon: Icons.dashboard,
              label: 'Dashboard',
            ),
            FloatingPillNavItem(
              icon: Icons.person_outline,
              selectedIcon: Icons.person,
              label: 'Profile',
            ),
          ],
          onTap: (index) {
            if (index == 0) {
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.adminDashboard,
                (_) => false,
              );
            }
          },
        );
    }
  }
}

class _ProfileData {
  const _ProfileData({
    required this.destination,
    required this.userId,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.vendorStall,
  });

  final AuthDestination destination;
  final String userId;
  final String displayName;
  final String email;
  final String? photoUrl;
  final StallModel? vendorStall;
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({required this.data, this.onEditName});

  final _ProfileData data;
  final VoidCallback? onEditName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = data.displayName.isNotEmpty
        ? data.displayName
        : switch (data.destination) {
            AuthDestination.buyer => 'PalengkeGo Buyer',
            AuthDestination.vendor => 'PalengkeGo Vendor',
            AuthDestination.admin => 'PalengkeGo Admin',
          };
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'P';

    final (roleLabel, roleIcon, roleBg, roleFg) = switch (data.destination) {
      AuthDestination.buyer => (
        'Buyer Account',
        Icons.shopping_bag_outlined,
        theme.colorScheme.primaryContainer,
        theme.colorScheme.onPrimaryContainer,
      ),
      AuthDestination.vendor => (
        'Verified Vendor',
        Icons.storefront_outlined,
        theme.colorScheme.secondaryContainer,
        theme.colorScheme.onSecondaryContainer,
      ),
      AuthDestination.admin => (
        'Administrator',
        Icons.admin_panel_settings_outlined,
        theme.colorScheme.tertiaryContainer,
        theme.colorScheme.onTertiaryContainer,
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: theme.colorScheme.primaryContainer,
              backgroundImage: data.photoUrl != null
                  ? NetworkImage(data.photoUrl!)
                  : null,
              child: data.photoUrl == null
                  ? Text(
                      initial,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (data.email.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      data.email,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: roleBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(roleIcon, size: 14, color: roleFg),
                        const SizedBox(width: 5),
                        Text(
                          roleLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: roleFg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (onEditName != null)
              IconButton(
                tooltip: 'Edit name',
                onPressed: onEditName,
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoleDetailsSection extends StatelessWidget {
  const _RoleDetailsSection({required this.data, this.onToggleStallOpen});

  final _ProfileData data;
  final ValueChanged<bool>? onToggleStallOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    switch (data.destination) {
      case AuthDestination.buyer:
        return Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(
                  'Buyer Workspace',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('My Pre-Orders'),
                subtitle: const Text('Track pickup & COD order status'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pushNamed(context, AppRoutes.buyerOrders),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.shopping_basket_outlined),
                title: const Text('Pre-Order Basket'),
                subtitle: const Text('Review items and checkout'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.cartCheckout),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.storefront_outlined),
                title: const Text('Apply as a Vendor'),
                subtitle: const Text('Open your own wet market stall'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.vendorApplication),
              ),
            ],
          ),
        );
      case AuthDestination.vendor:
        final stall = data.vendorStall;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (stall != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              stall.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Switch(
                            value: stall.isOpen,
                            onChanged: onToggleStallOpen,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      MarketSectionBadge(section: stall.section),
                      const SizedBox(height: 8),
                      Text(
                        '${stall.marketName} • ${stall.barangay}, ${stall.city}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text(
                      'Vendor Operations',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: const Text('Morning Inventory & Prices'),
                    subtitle: const Text('Manage products, stock, and photos'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.vendorInventory,
                      (_) => false,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.checklist_outlined),
                    title: const Text('Packing Checklist'),
                    subtitle: const Text('Pack and dispatch incoming orders'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.vendorChecklist,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      case AuthDestination.admin:
        return Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(
                  'Administrator Access',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.dashboard_outlined),
                title: const Text('Admin Dashboard'),
                subtitle: const Text(
                  'Review vendor applications, users, stalls, and reports',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.adminDashboard,
                  (_) => false,
                ),
              ),
            ],
          ),
        );
    }
  }
}
