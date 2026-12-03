import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../widgets/app_logo.dart';

/// Pickup stub shown after checkout (also cached locally via SharedPreferences).
class OrderConfirmationView extends StatelessWidget {
  const OrderConfirmationView({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'Pickup Confirmation Stub'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 72,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Pre-Order Reserved!',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Order ID: ${order.id}'),
                    Text('Stall: ${order.stallName}'),
                    Text(
                      'Pickup Time: ${order.pickupTimeLabel}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text('Payment: ${order.paymentMethod.label}'),
                    Text(
                      'Total (incl. ₱${order.serviceFee.toStringAsFixed(2)} fee): '
                      '₱${order.totalAmount.toStringAsFixed(2)}',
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
  }
}
