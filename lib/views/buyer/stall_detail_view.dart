import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../controllers/stall_board_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/stall_model.dart';
import '../widgets/app_logo.dart';
import '../widgets/market_section_badge.dart';
import '../widgets/product_price_card.dart';
import '../widgets/stall_image_view.dart';

/// Displays daily morning prices per kg/bundle for a selected wet market stall.
class StallDetailView extends StatefulWidget {
  const StallDetailView({super.key, required this.stall});

  final StallModel stall;

  @override
  State<StallDetailView> createState() => _StallDetailViewState();
}

class _StallDetailViewState extends State<StallDetailView> {
  bool _isLoadingProducts = false;
  String? _productLoadError;

  @override
  void initState() {
    super.initState();
    if (!widget.stall.isOpen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProducts();
    });
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoadingProducts = true;
      _productLoadError = null;
    });
    try {
      await context.read<StallBoardController>().loadProductsForStall(
        widget.stall.id,
      );
    } on FirebaseException catch (error) {
      if (mounted) {
        setState(
          () => _productLoadError =
              error.message ?? 'Could not load this stall’s products.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingProducts = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final board = context.watch<StallBoardController>();
    final orderCtrl = context.watch<OrderController>();
    final products = board.activeStallProducts;

    return Scaffold(
      appBar: AppBar(
        title: BrandedAppBarTitle(title: widget.stall.name),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              StallImageView(
                stall: widget.stall,
                height: 190,
                borderRadius: BorderRadius.zero,
              ),
              if (!widget.stall.isOpen)
                Positioned(
                  top: 14,
                  left: 14,
                  child: Chip(
                    avatar: Icon(
                      Icons.storefront_outlined,
                      size: 18,
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                    label: const Text('Temporarily closed'),
                    backgroundColor: Theme.of(context).colorScheme.errorContainer,
                    labelStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
            ],
          ),
          Container(
            color: Theme.of(context).colorScheme.surface,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarketSectionBadge(section: widget.stall.section),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 19,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.stall.marketName,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.stall.barangay}, ${widget.stall.city}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: !widget.stall.isOpen
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'This stall is closed and is not accepting pre-orders.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : _productLoadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _productLoadError!,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: _isLoadingProducts ? null : _loadProducts,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _isLoadingProducts
                ? const Center(child: CircularProgressIndicator())
                : products.isEmpty
                ? const Center(child: Text('No morning items posted yet.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return ProductPriceCard(
                        product: product,
                        canOrder: widget.stall.isOpen,
                        onAddToCart: () {
                          orderCtrl.addToCart(widget.stall, product);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added ${product.name} to pre-order.'),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: orderCtrl.totalItemCount == 0 || !widget.stall.isOpen
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.cartCheckout),
                  icon: Icon(
                    orderCtrl.paymentMethod.isDelivery
                        ? Icons.delivery_dining_outlined
                        : Icons.schedule,
                  ),
                  label: Text(
                    '${orderCtrl.paymentMethod.isDelivery ? 'Checkout Delivery' : 'Schedule Pickup'} (${orderCtrl.totalItemCount} items • ₱${orderCtrl.totalAmount.toStringAsFixed(2)})',
                  ),
                ),
              ),
            ),
    );
  }
}
