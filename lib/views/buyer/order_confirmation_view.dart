import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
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
                        const SizedBox(height: 10),
                        Text('Order ID: ${liveOrder.id}'),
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
                        Text(
                          'Total (incl. ₱${liveOrder.serviceFee.toStringAsFixed(2)} fee): '
                          '₱${liveOrder.totalAmount.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: () => Navigator.pushNamedAndRemoveUntil(
                            context,
                            AppRoutes.marketBoard,
                            (route) => false,
                          ),
                          child: const Text('Back to Stall Board'),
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
