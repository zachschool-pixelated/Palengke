import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../../models/user_model.dart';
import '../widgets/app_logo.dart';
import '../widgets/floating_pill_nav_bar.dart';

/// Core Feature 2: Easy Pre-Order, Pickup Scheduler, and COD Checkout.
class CartCheckoutView extends StatefulWidget {
  const CartCheckoutView({super.key, this.buyerOverride});

  final UserModel? buyerOverride;

  @override
  State<CartCheckoutView> createState() => _CartCheckoutViewState();
}

class _CartCheckoutViewState extends State<CartCheckoutView> {
  final _formKey = GlobalKey<FormState>();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final overridePhone = widget.buyerOverride?.phoneNumber ?? '';
    if (overridePhone.isNotEmpty) {
      _phoneCtrl.text = overridePhone;
    } else if (Firebase.apps.isNotEmpty) {
      _phoneCtrl.text = FirebaseAuth.instance.currentUser?.phoneNumber ?? '';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lastOrder = context.read<OrderController>().lastConfirmedOrder;
      if (lastOrder != null) {
        if (_addressCtrl.text.isEmpty &&
            (lastOrder.deliveryAddress?.isNotEmpty ?? false)) {
          _addressCtrl.text = lastOrder.deliveryAddress!;
        }
        if (_phoneCtrl.text.isEmpty && lastOrder.buyerPhone.isNotEmpty) {
          _phoneCtrl.text = lastOrder.buyerPhone;
        }
      }
    });
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  String _paymentSubtitle(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.mobileWallet:
        return 'Pay via GCash or Maya and pick up at the stall';
      case PaymentMethod.cashOnPickup:
        return 'Pay in cash when you pick up at the stall';
      case PaymentMethod.cashOnDelivery:
        return 'Pay in cash when your order is delivered';
    }
  }

  UserModel? _resolveBuyer(BuildContext context) {
    if (widget.buyerOverride != null) return widget.buyerOverride;
    final firebaseUser = Firebase.apps.isNotEmpty
        ? FirebaseAuth.instance.currentUser
        : null;
    if (firebaseUser == null) return null;
    return UserModel(
      id: firebaseUser.uid,
      name:
          firebaseUser.displayName ??
          firebaseUser.email ??
          'PalengkeGo buyer',
      phoneNumber: firebaseUser.phoneNumber ?? '',
      role: UserRole.buyer,
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderCtrl = context.watch<OrderController>();
    final items = orderCtrl.cartItems;
    final isDelivery = orderCtrl.paymentMethod.isDelivery;

    return Scaffold(
      appBar: AppBar(
        title: BrandedAppBarTitle(
          title: isDelivery
              ? 'Pre-Order & COD Checkout'
              : 'Pre-Order & Pickup Scheduler',
        ),
      ),
      bottomNavigationBar: items.isEmpty
          ? const BuyerFloatingNavBar(currentIndex: 2)
          : _StickyCheckoutBar(
              totalAmount: orderCtrl.totalAmount,
              isDelivery: isDelivery,
              isSubmitting: orderCtrl.isSubmitting,
              onConfirm: () => _handleSubmit(context, orderCtrl),
            ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_basket_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your pre-order basket is empty. Pick a stall first!',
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
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  if (orderCtrl.activeStall != null)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.storefront),
                        title: Text(orderCtrl.activeStall!.name),
                        subtitle: Text(
                          '${orderCtrl.activeStall!.marketName} • Tap to add more',
                        ),
                        onTap: orderCtrl.isSubmitting
                            ? null
                            : () => Navigator.pushNamed(
                                context,
                                AppRoutes.stallDetail,
                                arguments: orderCtrl.activeStall!,
                              ),
                        trailing: TextButton(
                          onPressed: orderCtrl.isSubmitting
                              ? null
                              : orderCtrl.clearCart,
                          child: const Text('Clear'),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  ...items.map((item) {
                    final theme = Theme.of(context);
                    return Card(
                      child: ListTile(
                        leading: item.product.imageUrl?.isNotEmpty == true
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  item.product.imageUrl!,
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      _cartItemPlaceholder(theme),
                                ),
                              )
                            : _cartItemPlaceholder(theme),
                        title: Text(item.product.name),
                        subtitle: Text(
                          '₱${item.product.pricePerUnit.toStringAsFixed(2)} / ${item.product.unitLabel} • '
                          '₱${item.lineTotal.toStringAsFixed(2)}',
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
                  const SizedBox(height: 10),
                  const Text(
                    'Payment Method',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  ...PaymentMethod.values.map((method) {
                    final theme = Theme.of(context);
                    final isSelected = orderCtrl.paymentMethod == method;
                    return Card(
                      color: isSelected
                          ? theme.colorScheme.primaryContainer.withValues(
                              alpha: 0.35,
                            )
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outlineVariant,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: ListTile(
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        leading: Icon(
                          isSelected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(
                          method.label,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(_paymentSubtitle(method)),
                        onTap: () => orderCtrl.setPaymentMethod(method),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  if (isDelivery) ...[
                    const Text(
                      'Delivery Details',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _addressCtrl,
                      maxLines: 2,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Delivery Address',
                        hintText: 'House/Unit, Street, Barangay, Landmark',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      validator: (value) {
                        if (!orderCtrl.paymentMethod.isDelivery) return null;
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter your delivery address';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Contact Phone Number',
                        hintText: '09XXXXXXXXX',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (value) {
                        if (!orderCtrl.paymentMethod.isDelivery) return null;
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Enter a contact phone number';
                        }
                        final digits = trimmed.replaceAll(RegExp(r'\D'), '');
                        if (digits.length < 10) {
                          return 'Enter a valid 10+ digit phone number';
                        }
                        return null;
                      },
                    ),
                  ] else ...[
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
                  ],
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
                  const SizedBox(height: 8),
                ],
              ),
            ),
    );
  }

  Widget _cartItemPlaceholder(ThemeData theme) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.shopping_bag_outlined,
        size: 20,
        color: theme.colorScheme.primary,
      ),
    );
  }

  Future<void> _handleSubmit(
    BuildContext context,
    OrderController orderCtrl,
  ) async {
    if (!_formKey.currentState!.validate()) return;
    final buyer = _resolveBuyer(context);
    if (buyer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sign in before placing an order.'),
        ),
      );
      return;
    }
    try {
      final confirmed = await orderCtrl.submitPreOrder(
        buyer,
        deliveryAddress: _addressCtrl.text,
        deliveryPhone: _phoneCtrl.text,
      );
      if (context.mounted && confirmed != null) {
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.orderConfirmation,
          arguments: confirmed,
        );
      }
    } on ArgumentError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.message?.toString() ?? 'Check your order details.',
            ),
          ),
        );
      }
    } on FirebaseException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.message ?? 'Could not submit the pre-order.',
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
  }
}

class _StickyCheckoutBar extends StatelessWidget {
  const _StickyCheckoutBar({
    required this.totalAmount,
    required this.isDelivery,
    required this.isSubmitting,
    required this.onConfirm,
  });

  final double totalAmount;
  final bool isDelivery;
  final bool isSubmitting;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Payable',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '₱${totalAmount.toStringAsFixed(2)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: FilledButton(
                    onPressed: isSubmitting ? null : onConfirm,
                    child: isSubmitting
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            isDelivery
                                ? 'Confirm COD Order'
                                : 'Confirm Pre-Order',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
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
