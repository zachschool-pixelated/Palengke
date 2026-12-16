import 'package:material_ui/material_ui.dart';

import '../../models/product_model.dart';

/// Card showing morning market price per kg/bundle, stock count, and Add button.
class ProductPriceCard extends StatelessWidget {
  const ProductPriceCard({
    super.key,
    required this.product,
    required this.onAddToCart,
    this.canOrder = true,
    this.quantityInCart = 0,
    this.onIncrement,
    this.onDecrement,
  });

  final ProductModel product;
  final VoidCallback onAddToCart;
  final bool canOrder;
  final int quantityInCart;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          product.isAvailable
                              ? '${product.stockCount} ${product.unitLabel} in stock'
                              : 'Out of stock for today',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: product.isAvailable
                                ? theme.colorScheme.onSurfaceVariant
                                : theme.colorScheme.error,
                          ),
                        ),
                      ),
                      if (product.isAvailable && product.stockCount <= 5) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Low stock',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (quantityInCart > 0 && canOrder)
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Decrease quantity',
                      visualDensity: VisualDensity.compact,
                      onPressed: onDecrement,
                      icon: Icon(
                        quantityInCart == 1
                            ? Icons.delete_outline
                            : Icons.remove,
                        size: 18,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      '$quantityInCart',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Increase quantity',
                      visualDensity: VisualDensity.compact,
                      onPressed: quantityInCart < product.stockCount
                          ? onIncrement
                          : null,
                      icon: Icon(
                        Icons.add,
                        size: 18,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              )
            else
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
