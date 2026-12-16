import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../controllers/stall_board_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../../models/stall_model.dart';
import '../widgets/app_logo.dart';

/// Order confirmation stub shown after checkout and updated live from order status.
class OrderConfirmationView extends StatelessWidget {
  const OrderConfirmationView({super.key, required this.order});

  final OrderModel order;

  IconData _statusIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Icons.check_circle_rounded;
      case OrderStatus.packing:
        return Icons.inventory_2_rounded;
      case OrderStatus.readyForPickup:
        return Icons.storefront_rounded;
      case OrderStatus.outForDelivery:
        return Icons.delivery_dining_rounded;
      case OrderStatus.completed:
        return Icons.verified_rounded;
    }
  }

  String _headline(OrderModel liveOrder) {
    switch (liveOrder.status) {
      case OrderStatus.pending:
        return liveOrder.isCashOnDelivery
            ? 'COD Order Placed!'
            : 'Pre-Order Reserved!';
      case OrderStatus.packing:
        return 'Vendor is Packing Your Order';
      case OrderStatus.readyForPickup:
        return 'Ready for Pickup!';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery!';
      case OrderStatus.completed:
        return 'Order Completed!';
    }
  }

  Future<void> _reorderFromStall(
    BuildContext context,
    OrderController orderCtrl,
    OrderModel liveOrder,
  ) async {
    StallModel? stall;
    try {
      final board = context.read<StallBoardController>();
      for (final candidate in board.filteredStalls) {
        if (candidate.id == liveOrder.stallId) {
          stall = candidate;
          break;
        }
      }
    } on ProviderNotFoundException {
      stall = null;
    }

    if (stall == null) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.marketBoard,
        (route) => false,
      );
      return;
    }

    for (final item in liveOrder.items) {
      for (var i = 0; i < item.quantity; i++) {
        orderCtrl.addToCart(stall, item.product);
      }
    }
    Navigator.pushNamed(context, AppRoutes.cartCheckout);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final orderCtrl = context.read<OrderController>();

    return StreamBuilder<OrderModel?>(
      stream: orderCtrl.watchOrder(order.id),
      initialData: order,
      builder: (context, snapshot) {
        final liveOrder = snapshot.data ?? order;
        if (liveOrder.status != order.status) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            orderCtrl.syncLastConfirmedOrder(liveOrder);
          });
        }

        return Scaffold(
          appBar: AppBar(
            title: BrandedAppBarTitle(
              title: liveOrder.isCashOnDelivery
                  ? 'Delivery Confirmation Stub'
                  : 'Pickup Confirmation Stub',
            ),
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _statusIcon(liveOrder.status),
                          size: 72,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _headline(liveOrder),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Chip(
                          label: Text(liveOrder.status.label),
                          backgroundColor: liveOrder.isDispatchedOrCompleted
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.secondaryContainer,
                          labelStyle: TextStyle(
                            color: liveOrder.isDispatchedOrCompleted
                                ? theme.colorScheme.onPrimaryContainer
                                : theme.colorScheme.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _OrderProgressTracker(
                          status: liveOrder.status,
                          isCashOnDelivery: liveOrder.isCashOnDelivery,
                        ),
                        const SizedBox(height: 12),
                        Text('Order ${liveOrder.shortRef}'),
                        Text('Stall: ${liveOrder.stallName}'),
                        if (liveOrder.isCashOnDelivery) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Delivery Address: ${liveOrder.deliveryAddress ?? 'Not specified'}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (liveOrder.buyerPhone.isNotEmpty)
                            Text('Contact Phone: ${liveOrder.buyerPhone}'),
                        ] else ...[
                          Text(
                            'Pickup Time: ${liveOrder.pickupTimeLabel}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text('Payment: ${liveOrder.paymentMethod.label}'),
                        const Divider(height: 20),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Items Ordered',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final item in liveOrder.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.quantity} ${item.product.unitLabel} • ${item.product.name}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                                Text(
                                  '₱${item.lineTotal.toStringAsFixed(2)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Divider(height: 18),
                        Text(
                          'Total (incl. ₱${liveOrder.serviceFee.toStringAsFixed(2)} fee): '
                          '₱${liveOrder.totalAmount.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    Navigator.pushNamedAndRemoveUntil(
                                      context,
                                      AppRoutes.marketBoard,
                                      (route) => false,
                                    ),
                                child: const Text('Stall Board'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                onPressed: () => _reorderFromStall(
                                  context,
                                  orderCtrl,
                                  liveOrder,
                                ),
                                child: const Text('Order Again'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OrderProgressTracker extends StatelessWidget {
  const _OrderProgressTracker({
    required this.status,
    required this.isCashOnDelivery,
  });

  final OrderStatus status;
  final bool isCashOnDelivery;

  int get _activeStep {
    switch (status) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.packing:
        return 1;
      case OrderStatus.readyForPickup:
      case OrderStatus.outForDelivery:
        return 2;
      case OrderStatus.completed:
        return 3;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final steps = [
      'Placed',
      'Packing',
      isCashOnDelivery ? 'On the Way' : 'Ready',
      'Done',
    ];
    final activeStep = _activeStep;

    return Row(
      children: List.generate(steps.length * 2 - 1, (index) {
        if (index.isOdd) {
          final isDone = (index ~/ 2) < activeStep;
          return Expanded(
            child: Container(
              height: 3,
              margin: const EdgeInsets.only(bottom: 18),
              color: isDone
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
            ),
          );
        }
        final stepIndex = index ~/ 2;
        final isReached = stepIndex <= activeStep;
        final isCurrent = stepIndex == activeStep;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isReached
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHighest,
                border: isCurrent
                    ? Border.all(
                        color: theme.colorScheme.primaryContainer,
                        width: 3,
                      )
                    : null,
              ),
              child: Icon(
                isReached ? Icons.check : Icons.circle,
                size: isReached ? 14 : 6,
                color: isReached
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              steps[stepIndex],
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                color: isReached
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
      }),
    );
  }
}
