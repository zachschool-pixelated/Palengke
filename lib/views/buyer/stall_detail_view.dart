import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../controllers/stall_board_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/stall_model.dart';
import '../widgets/app_logo.dart';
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StallBoardController>().loadProductsForStall(widget.stall.id);
    });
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
          StallImageView(
            stall: widget.stall,
            height: 190,
            borderRadius: BorderRadius.zero,
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.stall.marketName} • ${widget.stall.section.label}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.stall.barangay}, ${widget.stall.city}',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: products.isEmpty
                ? const Center(child: Text('No morning items posted yet.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return ProductPriceCard(
                        product: product,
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
      bottomNavigationBar: orderCtrl.totalItemCount == 0
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.cartCheckout),
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    'Schedule Pickup (${orderCtrl.totalItemCount} items • ₱${orderCtrl.totalAmount.toStringAsFixed(2)})',
                  ),
                ),
              ),
            ),
    );
  }
}
