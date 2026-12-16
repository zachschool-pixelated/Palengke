import '../core/constants/app_constants.dart';
import 'order_item_model.dart';

enum PaymentMethod {
  mobileWallet('Mobile Wallet (GCash / Maya)'),
  cashOnPickup('Cash on Pickup'),
  cashOnDelivery('Cash on Delivery (COD)');

  const PaymentMethod(this.label);
  final String label;

  bool get isDelivery => this == PaymentMethod.cashOnDelivery;
}

enum OrderStatus {
  pending('Pending'),
  packing('Packing'),
  readyForPickup('Ready for Pickup'),
  outForDelivery('Out for Delivery'),
  completed('Completed');

  const OrderStatus(this.label);
  final String label;
}

/// Customer order record shared across buyer checkout and vendor checklist.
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
    this.deliveryAddress,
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
  final String? deliveryAddress;
  final double serviceFee;
  final OrderStatus status;
  final DateTime createdAt;

  bool get isCashOnDelivery => paymentMethod.isDelivery;

  OrderStatus get readyStatus =>
      isCashOnDelivery ? OrderStatus.outForDelivery : OrderStatus.readyForPickup;

  bool get isDispatchedOrCompleted =>
      status == OrderStatus.readyForPickup ||
      status == OrderStatus.outForDelivery ||
      status == OrderStatus.completed;

  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.lineTotal);

  double get totalAmount => subtotal + serviceFee;

  bool get allItemsPacked =>
      items.isNotEmpty && items.every((item) => item.isPacked);

  String get shortRef {
    final trimmed = id.trim();
    if (trimmed.length <= 6) return '#$trimmed';
    return '#${trimmed.substring(trimmed.length - 4)}';
  }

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
      deliveryAddress: deliveryAddress,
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
        if (deliveryAddress != null && deliveryAddress!.isNotEmpty)
          'deliveryAddress': deliveryAddress,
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
    final paymentName = json['paymentMethod'] as String?;
    final statusName = json['status'] as String?;
    return OrderModel(
      id: json['id'] as String,
      buyerId: json['buyerId'] as String,
      buyerName: json['buyerName'] as String,
      buyerPhone: json['buyerPhone'] as String? ?? '',
      stallId: json['stallId'] as String,
      stallName: json['stallName'] as String,
      items: items,
      pickupTimeLabel: json['pickupTimeLabel'] as String? ?? '',
      paymentMethod: PaymentMethod.values.asNameMap()[paymentName] ??
          PaymentMethod.cashOnPickup,
      deliveryAddress: json['deliveryAddress'] as String?,
      serviceFee: (json['serviceFee'] as num).toDouble(),
      status: OrderStatus.values.asNameMap()[statusName] ?? OrderStatus.pending,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
