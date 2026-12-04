import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../../models/user_model.dart';
import '../widgets/app_logo.dart';

/// Core Feature 2: Easy Pre-Order and Pickup Scheduler.
class CartCheckoutView extends StatelessWidget {
  const CartCheckoutView({super.key});

  @override
  Widget build(BuildContext context) {
    final orderCtrl = context.watch<OrderController>();
    final items = orderCtrl.cartItems;

    return Scaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'Pre-Order & Pickup Scheduler'),
      ),
      body: items.isEmpty
          ? const Center(
              child: Text(
                'Your pre-order basket is empty. Pick a stall first!',
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (orderCtrl.activeStall != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.storefront),
                      title: Text(orderCtrl.activeStall!.name),
                      subtitle: Text(orderCtrl.activeStall!.marketName),
                    ),
                  ),
                const SizedBox(height: 10),
                ...items.map((item) {
                  return Card(
                    child: ListTile(
                      title: Text(item.product.name),
                      subtitle: Text(
                        '₱${item.product.pricePerUnit.toStringAsFixed(2)} / ${item.product.unitLabel}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () =>
                                orderCtrl.updateQuantity(item.product.id, -1),
                          ),
                          Text(
                            '${item.quantity}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () =>
                                orderCtrl.updateQuantity(item.product.id, 1),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 14),
                const Text(
                  'Select Morning Pickup Time',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppConstants.pickupTimeSlots.map((slot) {
                    return ChoiceChip(
                      label: Text(slot),
                      selected: orderCtrl.selectedPickupTime == slot,
                      onSelected: (_) => orderCtrl.setPickupTime(slot),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Payment Method',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                ...PaymentMethod.values.map((method) {
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        orderCtrl.paymentMethod == method
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(method.label),
                      onTap: () => orderCtrl.setPaymentMethod(method),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _SummaryRow(
                          label: 'Produce Subtotal',
                          amount: orderCtrl.subtotal,
                        ),
                        const SizedBox(height: 6),
                        _SummaryRow(
                          label: 'PalengkeGo Service Fee',
                          amount: orderCtrl.serviceFee,
                        ),
                        const Divider(height: 18),
                        _SummaryRow(
                          label: 'Total Payable',
                          amount: orderCtrl.totalAmount,
                          isBold: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: orderCtrl.isSubmitting
                      ? null
                      : () async {
                          final firebaseUser =
                              FirebaseAuth.instance.currentUser;
                          if (firebaseUser == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Sign in before placing an order.',
                                ),
                              ),
                            );
                            return;
                          }
                          final buyer = UserModel(
                            id: firebaseUser.uid,
                            name:
                                firebaseUser.displayName ??
                                firebaseUser.email ??
                                'PalengkeGo buyer',
                            phoneNumber: firebaseUser.phoneNumber ?? '',
                            role: UserRole.buyer,
                          );
                          try {
                            final confirmed = await orderCtrl.submitPreOrder(
                              buyer,
                            );
                            if (context.mounted && confirmed != null) {
                              Navigator.pushReplacementNamed(
                                context,
                                AppRoutes.orderConfirmation,
                                arguments: confirmed,
                              );
                            }
                          } on FirebaseException catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    error.message ??
                                        'Could not submit the pre-order.',
                                  ),
                                ),
                              );
                            }
                          } on StateError catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.message)),
                              );
                            }
                          }
                        },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: orderCtrl.isSubmitting
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : const Text('Confirm Pre-Order'),
                ),
              ],
            ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.amount,
    this.isBold = false,
  });

  final String label;
  final double amount;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      fontSize: isBold ? 16 : 14,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text('₱${amount.toStringAsFixed(2)}', style: style),
      ],
    );
  }
}
