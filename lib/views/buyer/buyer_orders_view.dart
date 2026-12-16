import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../../services/firebase_auth_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/floating_pill_nav_bar.dart';

enum _OrderFilter { all, active, completed }

/// Displays live order history for the signed-in buyer.
class BuyerOrdersView extends StatefulWidget {
  const BuyerOrdersView({super.key});

  @override
  State<BuyerOrdersView> createState() => _BuyerOrdersViewState();
}

class _BuyerOrdersViewState extends State<BuyerOrdersView> {
  _OrderFilter _filter = _OrderFilter.all;

  @override
  Widget build(BuildContext context) {
    final buyerId = context.read<AuthGateway>().currentUserId;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const BrandedAppBarTitle(title: 'My Orders')),
      bottomNavigationBar: const BuyerFloatingNavBar(currentIndex: 1),
      body: buyerId == null || buyerId.isEmpty
          ? const Center(child: Text('Sign in to view your orders.'))
          : StreamBuilder<List<OrderModel>>(
              stream: context.read<OrderController>().watchOrdersForBuyer(
                buyerId,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('Could not load orders: ${snapshot.error}'),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final orders = snapshot.data!;
                if (orders.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 48,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No orders yet. Pick a stall on the board to place a pre-order.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 46),
                            ),
                            onPressed: () => Navigator.pushNamedAndRemoveUntil(
                              context,
                              AppRoutes.marketBoard,
                              (_) => false,
                            ),
                            icon: const Icon(Icons.storefront_outlined),
                            label: const Text('Browse Market Stalls'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final filteredOrders = orders.where((order) {
                  switch (_filter) {
                    case _OrderFilter.all:
                      return true;
                    case _OrderFilter.active:
                      return order.status != OrderStatus.completed;
                    case _OrderFilter.completed:
                      return order.status == OrderStatus.completed;
                  }
                }).toList();

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
                      child: Row(
                        children: [
                          for (final option in _OrderFilter.values) ...[
                            if (option != _OrderFilter.all)
                              const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(switch (option) {
                                _OrderFilter.all => 'All (${orders.length})',
                                _OrderFilter.active =>
                                  'Active (${orders.where((o) => o.status != OrderStatus.completed).length})',
                                _OrderFilter.completed =>
                                  'Completed (${orders.where((o) => o.status == OrderStatus.completed).length})',
                              }),
                              selected: _filter == option,
                              onSelected: (_) =>
                                  setState(() => _filter = option),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: filteredOrders.isEmpty
                          ? const Center(
                              child: Text('No orders match this filter.'),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(14),
                              itemCount: filteredOrders.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final order = filteredOrders[index];
                                final itemCount = order.items.fold<int>(
                                  0,
                                  (sum, item) => sum + item.quantity,
                                );
                                final itemLabel = itemCount == 1
                                    ? '1 item'
                                    : '$itemCount items';
                                final modeSummary = order.isCashOnDelivery
                                    ? 'COD Delivery'
                                    : 'Pickup ${order.pickupTimeLabel}';

                                return Card(
                                  child: ListTile(
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            order.stallName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        Chip(
                                          label: Text(order.status.label),
                                          visualDensity: VisualDensity.compact,
                                          backgroundColor:
                                              order.isDispatchedOrCompleted
                                              ? theme
                                                    .colorScheme
                                                    .primaryContainer
                                              : theme
                                                    .colorScheme
                                                    .secondaryContainer,
                                          labelStyle: TextStyle(
                                            fontSize: 12,
                                            color: order.isDispatchedOrCompleted
                                                ? theme
                                                      .colorScheme
                                                      .onPrimaryContainer
                                                : theme
                                                      .colorScheme
                                                      .onSecondaryContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        '${order.shortRef} • $itemLabel • $modeSummary\n'
                                        'Total: ₱${order.totalAmount.toStringAsFixed(2)}',
                                      ),
                                    ),
                                    isThreeLine: true,
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () => Navigator.pushNamed(
                                      context,
                                      AppRoutes.orderConfirmation,
                                      arguments: order,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
