import 'dart:async';

import '../models/order_item_model.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../models/stall_model.dart';

/// Data repository abstraction for stalls, daily prices, and pre-orders.
/// Replace [InMemoryMarketRepository] with a Cloud Firestore implementation
/// (`cloud_firestore`) for real-time multi-device synchronization.
abstract class MarketRepository {
  Future<List<StallModel>> getStalls();
  Future<List<ProductModel>> getProductsForStall(String stallId);
  Future<void> upsertProduct(ProductModel product);
  Future<void> deleteProduct(String productId);
  Future<void> placeOrder(OrderModel order);
  Future<List<OrderModel>> getOrdersForStall(String stallId);
  Stream<List<OrderModel>> watchOrdersForStall(String stallId);
  Stream<List<OrderModel>> watchOrdersForBuyer(String buyerId);
  Stream<OrderModel?> watchOrder(String orderId);
  Future<void> updateOrder(OrderModel updatedOrder);
}

/// Seeded in-memory repository modeled after local wet market operations.
class InMemoryMarketRepository implements MarketRepository {
  InMemoryMarketRepository() {
    _seedInitialData();
  }

  final List<StallModel> _stalls = [];
  final List<ProductModel> _products = [];
  final List<OrderModel> _orders = [];
  final Map<String, StreamController<OrderModel?>> _orderWatchers = {};
  final Map<String, StreamController<List<OrderModel>>> _stallOrderWatchers = {};
  final Map<String, StreamController<List<OrderModel>>> _buyerOrderWatchers = {};

  void _seedInitialData() {
    _stalls.addAll(const [
      StallModel(
        id: 'stall-1',
        vendorId: 'vendor-1',
        name: "Ate Maria's Fresh Gulay",
        section: MarketSection.vegetables,
        marketName: 'Bankerohan Public Market',
        city: 'City of Davao',
        barangay: 'Poblacion District (Bankerohan)',
        imageAssetPath: 'assets/images/stalls/vegetables.png',
        isPriorityFeatured: true,
      ),
      StallModel(
        id: 'stall-2',
        vendorId: 'vendor-2',
        name: 'Kuya Ben Karnehan',
        section: MarketSection.meat,
        marketName: 'Bankerohan Public Market',
        city: 'City of Davao',
        barangay: 'Poblacion District (Bankerohan)',
        imageAssetPath: 'assets/images/stalls/meat.png',
        isPriorityFeatured: true,
      ),
      StallModel(
        id: 'stall-3',
        vendorId: 'vendor-3',
        name: 'Nanay Rosa Seafoods',
        section: MarketSection.seafood,
        marketName: 'Agdao Public Market',
        city: 'City of Davao',
        barangay: 'Agdao Proper',
        imageAssetPath: 'assets/images/stalls/seafood.png',
      ),
      StallModel(
        id: 'stall-4',
        vendorId: 'vendor-4',
        name: 'Davao Tropical Fruits',
        section: MarketSection.fruits,
        marketName: 'Toril Public Market',
        city: 'City of Davao',
        barangay: 'Toril Poblacion',
        imageAssetPath: 'assets/images/stalls/fruits.png',
      ),
    ]);

    final now = DateTime.now();
    _products.addAll([
      ProductModel(
        id: 'prod-1',
        stallId: 'stall-1',
        name: 'Kangkong (Fresh Bundle)',
        unitLabel: 'bundle',
        pricePerUnit: 20.0,
        stockCount: 35,
        updatedAt: now,
      ),
      ProductModel(
        id: 'prod-2',
        stallId: 'stall-1',
        name: 'Kamatis (Tomatoes)',
        unitLabel: 'kg',
        pricePerUnit: 85.0,
        stockCount: 22,
        updatedAt: now,
      ),
      ProductModel(
        id: 'prod-3',
        stallId: 'stall-1',
        name: 'Sibuyas Pula (Red Onion)',
        unitLabel: 'kg',
        pricePerUnit: 140.0,
        stockCount: 18,
        updatedAt: now,
      ),
      ProductModel(
        id: 'prod-4',
        stallId: 'stall-2',
        name: 'Pork Kasim (Shoulder)',
        unitLabel: 'kg',
        pricePerUnit: 330.0,
        stockCount: 15,
        updatedAt: now,
      ),
      ProductModel(
        id: 'prod-5',
        stallId: 'stall-2',
        name: 'Dressed Whole Chicken',
        unitLabel: 'kg',
        pricePerUnit: 195.0,
        stockCount: 20,
        updatedAt: now,
      ),
      ProductModel(
        id: 'prod-6',
        stallId: 'stall-3',
        name: 'Fresh Bangus (Milkfish)',
        unitLabel: 'kg',
        pricePerUnit: 210.0,
        stockCount: 16,
        updatedAt: now,
      ),
      ProductModel(
        id: 'prod-7',
        stallId: 'stall-4',
        name: 'Lakatan Bananas',
        unitLabel: 'kg',
        pricePerUnit: 75.0,
        stockCount: 30,
        updatedAt: now,
      ),
    ]);

    // Pre-seeded morning order so the vendor packing checklist has live items.
    _orders.add(
      OrderModel(
        id: 'ORD-1001',
        buyerId: 'buyer-sample',
        buyerName: 'Carla Santos (Carinderia)',
        buyerPhone: '09171234567',
        stallId: 'stall-1',
        stallName: "Ate Maria's Fresh Gulay",
        items: [
          OrderItemModel(product: _products[0], quantity: 3),
          OrderItemModel(product: _products[1], quantity: 2),
        ],
        pickupTimeLabel: '7:00 AM',
        paymentMethod: PaymentMethod.mobileWallet,
        status: OrderStatus.packing,
        createdAt: now,
      ),
    );
  }

  @override
  Future<List<StallModel>> getStalls() async {
    // Priority-subscribed stalls (₱100/mo) appear first in the directory.
    final sorted = List<StallModel>.from(_stalls)
      ..sort((a, b) {
        if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
        if (a.isPriorityFeatured == b.isPriorityFeatured) {
          return a.name.compareTo(b.name);
        }
        return a.isPriorityFeatured ? -1 : 1;
      });
    return sorted;
  }

  @override
  Future<List<ProductModel>> getProductsForStall(String stallId) async {
    return _products.where((p) => p.stallId == stallId).toList();
  }

  @override
  Future<void> upsertProduct(ProductModel product) async {
    final idx = _products.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      _products[idx] = product;
    } else {
      _products.add(product);
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    _products.removeWhere((p) => p.id == productId);
  }

  @override
  Future<void> placeOrder(OrderModel order) async {
    final stallIndex = _stalls.indexWhere((stall) => stall.id == order.stallId);
    if (stallIndex < 0 || !_stalls[stallIndex].isOpen) {
      throw StateError('This stall is closed and cannot accept orders.');
    }
    _orders.insert(0, order);
    _notifyOrderWatchers(order);

    // Deduct stock counts upon pre-order confirmation.
    for (final item in order.items) {
      final idx = _products.indexWhere((p) => p.id == item.product.id);
      if (idx >= 0) {
        final current = _products[idx];
        final nextStock = (current.stockCount - item.quantity).clamp(0, 9999);
        _products[idx] = current.copyWith(
          stockCount: nextStock,
          updatedAt: DateTime.now(),
        );
      }
    }
  }

  @override
  Future<List<OrderModel>> getOrdersForStall(String stallId) async {
    return _orders.where((o) => o.stallId == stallId).toList();
  }

  @override
  Stream<List<OrderModel>> watchOrdersForStall(String stallId) {
    return _watchOrderList(
      key: stallId,
      watchers: _stallOrderWatchers,
      snapshot: () => _orders.where((o) => o.stallId == stallId).toList(),
    );
  }

  @override
  Stream<List<OrderModel>> watchOrdersForBuyer(String buyerId) {
    return _watchOrderList(
      key: buyerId,
      watchers: _buyerOrderWatchers,
      snapshot: () => _orders.where((o) => o.buyerId == buyerId).toList(),
    );
  }

  @override
  Stream<OrderModel?> watchOrder(String orderId) {
    return Stream<OrderModel?>.multi((controller) {
      OrderModel? currentOrder;
      for (final order in _orders) {
        if (order.id == orderId) {
          currentOrder = order;
          break;
        }
      }
      controller.add(currentOrder);
      final subscription = _orderWatchers
          .putIfAbsent(
            orderId,
            () => StreamController<OrderModel?>.broadcast(),
          )
          .stream
          .listen(controller.add, onError: controller.addError);
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<void> updateOrder(OrderModel updatedOrder) async {
    final idx = _orders.indexWhere((o) => o.id == updatedOrder.id);
    if (idx >= 0) {
      _orders[idx] = updatedOrder;
      _notifyOrderWatchers(updatedOrder);
    }
  }

  Stream<List<OrderModel>> _watchOrderList({
    required String key,
    required Map<String, StreamController<List<OrderModel>>> watchers,
    required List<OrderModel> Function() snapshot,
  }) {
    return Stream<List<OrderModel>>.multi((controller) {
      controller.add(snapshot());
      final subscription = watchers
          .putIfAbsent(
            key,
            () => StreamController<List<OrderModel>>.broadcast(),
          )
          .stream
          .listen(controller.add, onError: controller.addError);
      controller.onCancel = subscription.cancel;
    });
  }

  void _notifyOrderWatchers(OrderModel order) {
    _orderWatchers[order.id]?.add(order);
    _stallOrderWatchers[order.stallId]?.add(
      _orders.where((o) => o.stallId == order.stallId).toList(),
    );
    _buyerOrderWatchers[order.buyerId]?.add(
      _orders.where((o) => o.buyerId == order.buyerId).toList(),
    );
  }
}
