import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/vendor_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../../services/firebase_auth_service.dart';
import '../widgets/app_logo.dart';

/// Core Feature 3: Vendor Packing Checklist and Order Management.
class VendorPackingChecklistView extends StatefulWidget {
  const VendorPackingChecklistView({super.key});

  @override
  State<VendorPackingChecklistView> createState() =>
      _VendorPackingChecklistViewState();
}

class _VendorPackingChecklistViewState
    extends State<VendorPackingChecklistView> {
  String? _stallId;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadVendorStall();
    });
  }

  Future<void> _loadVendorStall() async {
    try {
      final authGateway = context.read<AuthGateway>();
      final vendorController = context.read<VendorController>();
      final stallId = await authGateway.getVendorStallId();
      if (stallId == null || stallId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _loadError = 'This account does not have an approved vendor stall.';
        });
        return;
      }
      await vendorController.loadVendorWorkspace(stallId);
      if (mounted) setState(() => _stallId = stallId);
    } on FirebaseException catch (error) {
      if (mounted) {
        setState(
          () => _loadError =
              error.message ?? 'Could not load vendor account details.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendor = context.watch<VendorController>();
    final stallId = _stallId;

    return Scaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'Vendor Packing Checklist'),
        actions: [
          IconButton(
            tooltip: 'Manage Daily Prices',
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.vendorInventory),
          ),
          IconButton(
            tooltip: 'Refresh Orders',
            icon: const Icon(Icons.refresh),
            onPressed: stallId == null
                ? null
                : () => vendor.loadVendorWorkspace(stallId),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                await context.read<AuthGateway>().signOut();
                if (context.mounted) {
                  Navigator.pushReplacementNamed(context, AppRoutes.login);
                }
              } on FirebaseAuthException catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(firebaseAuthErrorMessage(error))),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: _loadError != null
          ? Center(child: Text(_loadError!))
          : stallId == null || vendor.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (vendor.isUsingCachedOrders || vendor.loadError != null)
                  MaterialBanner(
                    content: Text(
                      vendor.loadError ??
                          'Offline mode: Showing cached packing checklist.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => vendor.loadVendorWorkspace(stallId),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                Expanded(
                  child: vendor.incomingOrders.isEmpty
                      ? const Center(
                          child: Text('No morning pre-orders received yet.'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: vendor.incomingOrders.length,
                          itemBuilder: (context, orderIdx) {
                            final order = vendor.incomingOrders[orderIdx];
                            return _OrderChecklistCard(
                              order: order,
                              onToggleItem: (itemIdx, checked) {
                                vendor.toggleOrderItemPacked(
                                  orderId: order.id,
                                  itemIndex: itemIdx,
                                  isPacked: checked,
                                );
                              },
                              onMarkReady: () {
                                vendor.markOrderReadyForPickup(order.id);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _OrderChecklistCard extends StatelessWidget {
  const _OrderChecklistCard({
    required this.order,
    required this.onToggleItem,
    required this.onMarkReady,
  });

  final OrderModel order;
  final void Function(int itemIndex, bool checked) onToggleItem;
  final VoidCallback onMarkReady;

  @override
  Widget build(BuildContext context) {
    final isReady = order.status == OrderStatus.readyForPickup;
    final packedCount = order.items.where((item) => item.isPacked).length;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order.buyerName} (${order.id})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Chip(
                  label: Text(order.status.label),
                  backgroundColor: isReady
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.secondaryContainer,
                  labelStyle: TextStyle(
                    color: isReady
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
            Text(
              'Pickup: ${order.pickupTimeLabel} • ${order.paymentMethod.label}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Packed $packedCount of ${order.items.length} items',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Divider(height: 16),
            ...List.generate(order.items.length, (idx) {
              final item = order.items[idx];
              return CheckboxListTile(
                value: item.isPacked,
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${item.quantity} ${item.product.unitLabel} — ${item.product.name}',
                ),
                subtitle: Text('₱${item.lineTotal.toStringAsFixed(2)}'),
                onChanged: isReady
                    ? null
                    : (checked) => onToggleItem(idx, checked ?? false),
              );
            }),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (!isReady && order.allItemsPacked)
                    ? onMarkReady
                    : null,
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(
                  isReady
                      ? 'Customer Notified for Pickup'
                      : 'Mark Ready for Pickup',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
