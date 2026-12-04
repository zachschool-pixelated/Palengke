import 'package:material_ui/material_ui.dart';

import '../../models/product_model.dart';

/// Card showing morning market price per kg/bundle, stock count, and Add button.
class ProductPriceCard extends StatelessWidget {
  const ProductPriceCard({
    super.key,
    required this.product,
    required this.onAddToCart,
    this.canOrder = true,
  });

  final ProductModel product;
  final VoidCallback onAddToCart;
  final bool canOrder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₱${product.pricePerUnit.toStringAsFixed(2)} / ${product.unitLabel}',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.isAvailable
                        ? 'Available stock: ${product.stockCount} ${product.unitLabel}(s)'
                        : 'Out of stock for today',
                    style: TextStyle(
                      fontSize: 12,
                      color: product.isAvailable
                          ? Colors.grey.shade700
                          : Colors.red.shade700,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: product.isAvailable && canOrder ? onAddToCart : null,
              icon: const Icon(Icons.add_shopping_cart, size: 18),
              label: const Text('Pre-Order'),
            ),
          ],
        ),
      ),
    );
  }
}
