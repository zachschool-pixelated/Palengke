import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/vendor_controller.dart';
import '../../models/order_model.dart';
import '../../services/firebase_auth_service.dart';
import '../../services/notification_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/floating_pill_nav_bar.dart';

enum _ChecklistFilter { toPack, completed, all }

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
  _ChecklistFilter _filter = _ChecklistFilter.toPack;
  final Set<String> _updatingOrderIds = {};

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
      if (!mounted) return;
      final userId = authGateway.currentUserId;
      if (userId != null && userId.isNotEmpty) {
        await OrderNotificationCoordinator.maybeOf(context)?.startForVendor(
          userId: userId,
          stallId: stallId,
        );
      }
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

  Future<void> _runOrderUpdate(
    BuildContext context,
    VendorController vendor,
    String orderId,
    Future<bool> Function() action,
  ) async {
    setState(() => _updatingOrderIds.add(orderId));
    try {
      final succeeded = await action();
      if (!succeeded && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(vendor.loadError ?? 'Could not update order.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingOrderIds.remove(orderId));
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
            tooltip: 'Refresh Orders',
            icon: const Icon(Icons.refresh),
            onPressed: stallId == null
                ? null
                : () => vendor.loadVendorWorkspace(stallId),
          ),
        ],
      ),
      bottomNavigationBar: const VendorFloatingNavBar(currentIndex: 2),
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
                      : Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                              child: SizedBox(
                                width: double.infinity,
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    for (final option in _ChecklistFilter.values)
                                      ChoiceChip(
                                        label: Text(switch (option) {
                                          _ChecklistFilter.toPack =>
                                            'To Pack (${vendor.incomingOrders.where((o) => o.status != OrderStatus.completed).length})',
                                          _ChecklistFilter.completed =>
                                            'Completed (${vendor.incomingOrders.where((o) => o.status == OrderStatus.completed).length})',
                                          _ChecklistFilter.all =>
                                            'All (${vendor.incomingOrders.length})',
                                        }),
                                        selected: _filter == option,
                                        onSelected: (_) =>
                                            setState(() => _filter = option),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final filtered = vendor.incomingOrders.where((
                                    order,
                                  ) {
                                    switch (_filter) {
                                      case _ChecklistFilter.toPack:
                                        return order.status !=
                                            OrderStatus.completed;
                                      case _ChecklistFilter.completed:
                                        return order.status ==
                                            OrderStatus.completed;
                                      case _ChecklistFilter.all:
                                        return true;
                                    }
                                  }).toList();
                                  if (filtered.isEmpty) {
                                    return const Center(
                                      child: Text(
                                        'No orders in this checklist view.',
                                      ),
                                    );
                                  }
                                  return RefreshIndicator(
                                    onRefresh: () =>
                                        vendor.loadVendorWorkspace(stallId),
                                    child: ListView.builder(
                                      padding: const EdgeInsets.all(12),
                                      itemCount: filtered.length,
                                      itemBuilder: (context, orderIdx) {
                                        final order = filtered[orderIdx];
                                        return _OrderChecklistCard(
                                          order: order,
                                          isUpdating: _updatingOrderIds
                                              .contains(order.id),
                                          onToggleItem: (itemIdx, checked) {
                                            _runOrderUpdate(
                                              context,
                                              vendor,
                                              order.id,
                                              () => vendor.toggleOrderItemPacked(
                                                orderId: order.id,
                                                itemIndex: itemIdx,
                                                isPacked: checked,
                                              ),
                                            );
                                          },
                                          onMarkReady: () {
                                            _runOrderUpdate(
                                              context,
                                              vendor,
                                              order.id,
                                              () => vendor.markOrderReady(
                                                order.id,
                                              ),
                                            );
                                          },
                                          onMarkCompleted: () {
                                            _runOrderUpdate(
                                              context,
                                              vendor,
                                              order.id,
                                              () => vendor.markOrderCompleted(
                                                order.id,
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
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
    required this.isUpdating,
    required this.onToggleItem,
    required this.onMarkReady,
    required this.onMarkCompleted,
  });

  final OrderModel order;
  final bool isUpdating;
  final void Function(int itemIndex, bool checked) onToggleItem;
  final VoidCallback onMarkReady;
  final VoidCallback onMarkCompleted;

  @override
  Widget build(BuildContext context) {
    final isDispatched = order.isDispatchedOrCompleted;
    final isCompleted = order.status == OrderStatus.completed;
    final isCod = order.isCashOnDelivery;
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
                    '${order.buyerName} • ${order.shortRef}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Chip(
                  label: Text(order.status.label),
                  backgroundColor: isDispatched
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.secondaryContainer,
                  labelStyle: TextStyle(
                    color: isDispatched
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _metaRow(
              theme,
              isCod ? Icons.local_shipping_outlined : Icons.schedule_outlined,
              isCod
                  ? 'COD Delivery • ${order.deliveryAddress ?? 'Address not provided'}'
                  : 'Pickup: ${order.pickupTimeLabel}',
            ),
            if (order.buyerPhone.isNotEmpty) ...[
              const SizedBox(height: 4),
              _metaRow(theme, Icons.phone_outlined, order.buyerPhone),
            ],
            const SizedBox(height: 4),
            _metaRow(
              theme,
              Icons.payments_outlined,
              order.paymentMethod.label,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Packed $packedCount of ${order.items.length} items',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Total: ₱${order.totalAmount.toStringAsFixed(2)}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: order.items.isEmpty
                    ? 0
                    : packedCount / order.items.length,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            const Divider(height: 18),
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
                onChanged: (isDispatched || isUpdating)
                    ? null
                    : (checked) => onToggleItem(idx, checked ?? false),
              );
            }),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (!isDispatched && order.allItemsPacked && !isUpdating)
                    ? onMarkReady
                    : null,
                icon: isUpdating && !isDispatched
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        isCod
                            ? Icons.delivery_dining_outlined
                            : Icons.notifications_active_outlined,
                      ),
                label: Text(
                  isCompleted
                      ? 'Order Completed'
                      : isDispatched
                      ? (isCod
                            ? 'Customer Notified (Out for Delivery)'
                            : 'Customer Notified for Pickup')
                      : (isCod
                            ? 'Mark Out for Delivery'
                            : 'Mark Ready for Pickup'),
                ),
              ),
            ),
            if (isDispatched && !isCompleted) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isUpdating ? null : onMarkCompleted,
                  icon: isUpdating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    isCod ? 'Mark as Delivered' : 'Mark as Picked Up',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metaRow(ThemeData theme, IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            icon,
            size: 15,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
