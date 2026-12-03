import 'product_model.dart';

/// Line item inside a buyer's basket or vendor packing checklist.
class OrderItemModel {
  const OrderItemModel({
    required this.product,
    required this.quantity,
    this.isPacked = false,
  });

  final ProductModel product;
  final int quantity;
  final bool isPacked;

  double get lineTotal => product.pricePerUnit * quantity;

  OrderItemModel copyWith({
    ProductModel? product,
    int? quantity,
    bool? isPacked,
  }) {
    return OrderItemModel(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      isPacked: isPacked ?? this.isPacked,
    );
  }

  Map<String, dynamic> toJson() => {
        'product': product.toJson(),
        'quantity': quantity,
        'isPacked': isPacked,
      };

  factory OrderItemModel.fromJson(Map<String, dynamic> json) => OrderItemModel(
        product: ProductModel.fromJson(
          json['product'] as Map<String, dynamic>,
        ),
        quantity: (json['quantity'] as num).toInt(),
        isPacked: (json['isPacked'] as bool?) ?? false,
      );
}
