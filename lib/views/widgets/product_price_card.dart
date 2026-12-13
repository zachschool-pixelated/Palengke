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
            if (product.imageUrl?.isNotEmpty == true) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  product.imageUrl!,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 72,
                    height: 72,
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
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
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.isAvailable
                        ? '${product.stockCount} ${product.unitLabel} in stock'
                        : 'Out of stock for today',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: product.isAvailable
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
              ),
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
