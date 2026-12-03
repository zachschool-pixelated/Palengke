import '../core/constants/app_constants.dart';
import 'order_item_model.dart';

enum PaymentMethod {
  mobileWallet('Mobile Wallet (GCash / Maya)'),
  cashOnPickup('Cash on Pickup');

  const PaymentMethod(this.label);
  final String label;
}

enum OrderStatus {
  pending('Pending'),
  packing('Packing'),
  readyForPickup('Ready for Pickup'),
  completed('Completed');

  const OrderStatus(this.label);
  final String label;
}

/// Customer pre-order record shared across buyer checkout and vendor checklist.
class OrderModel {
  const OrderModel({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
    required this.stallId,
    required this.stallName,
    required this.items,
    required this.pickupTimeLabel,
    required this.paymentMethod,
    this.serviceFee = AppConstants.serviceFeePhp,
    this.status = OrderStatus.pending,
    required this.createdAt,
  });

  final String id;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;
  final String stallId;
  final String stallName;
  final List<OrderItemModel> items;
  final String pickupTimeLabel;
  final PaymentMethod paymentMethod;
  final double serviceFee;
  final OrderStatus status;
  final DateTime createdAt;

  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.lineTotal);

  double get totalAmount => subtotal + serviceFee;

  bool get allItemsPacked =>
      items.isNotEmpty && items.every((item) => item.isPacked);

  OrderModel copyWith({
    List<OrderItemModel>? items,
    OrderStatus? status,
  }) {
    return OrderModel(
      id: id,
      buyerId: buyerId,
      buyerName: buyerName,
      buyerPhone: buyerPhone,
      stallId: stallId,
      stallName: stallName,
      items: items ?? this.items,
      pickupTimeLabel: pickupTimeLabel,
      paymentMethod: paymentMethod,
      serviceFee: serviceFee,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'buyerPhone': buyerPhone,
        'stallId': stallId,
        'stallName': stallName,
        'items': items.map((e) => e.toJson()).toList(),
        'productQuantities': {
          for (final item in items)
            item.product.id: item.quantity,
        },
        'packedItems': {
          for (final item in items)
            if (item.isPacked) item.product.id: true,
        },
        'pickupTimeLabel': pickupTimeLabel,
        'paymentMethod': paymentMethod.name,
        'serviceFee': serviceFee,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final packedItems =
        json['packedItems'] as Map<String, dynamic>? ?? const {};
    final items = (json['items'] as List<dynamic>)
        .map((value) => OrderItemModel.fromJson(value as Map<String, dynamic>))
        .map(
          (item) => item.copyWith(
            isPacked:
                item.isPacked || packedItems[item.product.id] == true,
          ),
        )
        .toList();
    return OrderModel(
      id: json['id'] as String,
      buyerId: json['buyerId'] as String,
      buyerName: json['buyerName'] as String,
      buyerPhone: json['buyerPhone'] as String,
      stallId: json['stallId'] as String,
      stallName: json['stallName'] as String,
      items: items,
      pickupTimeLabel: json['pickupTimeLabel'] as String,
      paymentMethod: PaymentMethod.values.byName(
        json['paymentMethod'] as String,
      ),
      serviceFee: (json['serviceFee'] as num).toDouble(),
      status: OrderStatus.values.byName(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
