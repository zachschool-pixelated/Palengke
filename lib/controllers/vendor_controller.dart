import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/order_model.dart';
import '../models/product_model.dart';
import '../services/local_cache_service.dart';
import '../services/market_repository.dart';

/// MVC Controller for Vendor Inventory Management & Packing Checklist.
class VendorController extends ChangeNotifier {
  VendorController({
    required this._repository,
    required this._cacheService,
  });

  final MarketRepository _repository;
  final LocalCacheService _cacheService;

  List<ProductModel> _inventory = [];
  List<OrderModel> _incomingOrders = [];
  bool _isLoading = false;
  bool _isUsingCachedOrders = false;
  String? _loadError;

  List<ProductModel> get inventory => _inventory;
  List<OrderModel> get incomingOrders => _incomingOrders;
  bool get isLoading => _isLoading;
  bool get isUsingCachedOrders => _isUsingCachedOrders;
  String? get loadError => _loadError;

  Future<void> loadVendorWorkspace(String stallId) async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    try {
      _inventory = await _repository.getProductsForStall(stallId);
      final remoteOrders = await _repository.getOrdersForStall(stallId);
      _incomingOrders = remoteOrders;
      _isUsingCachedOrders = false;
      await _cacheService.cacheOrders(remoteOrders);
    } on FirebaseException catch (error) {
      _loadError = error.message ?? 'Could not load vendor data from Firebase.';
      _incomingOrders = await _cacheService.loadCachedOrders();
      _isUsingCachedOrders = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveProduct({
    required String stallId,
    String? existingProductId,
    required String name,
    required String unitLabel,
    required double pricePerUnit,
    required int stockCount,
    String? imageUrl,
  }) async {
    final product = ProductModel(
      id: existingProductId ?? 'prod-${DateTime.now().millisecondsSinceEpoch}',
      stallId: stallId,
      name: name.trim(),
      unitLabel: unitLabel.trim(),
      pricePerUnit: pricePerUnit,
      stockCount: stockCount,
      updatedAt: DateTime.now(),
      imageUrl: imageUrl,
    );

    await _repository.upsertProduct(product);
    _inventory = await _repository.getProductsForStall(stallId);
    notifyListeners();
  }

  Future<void> toggleOrderItemPacked({
    required String orderId,
    required int itemIndex,
    required bool isPacked,
  }) async {
    final orderIdx = _incomingOrders.indexWhere((o) => o.id == orderId);
    if (orderIdx < 0) return;

    final order = _incomingOrders[orderIdx];
    final updatedItems = List.of(order.items);
    updatedItems[itemIndex] =
        updatedItems[itemIndex].copyWith(isPacked: isPacked);

    final updatedOrder = order.copyWith(
      items: updatedItems,
      status: OrderStatus.packing,
    );

    _incomingOrders[orderIdx] = updatedOrder;
    await _repository.updateOrder(updatedOrder);
    await _cacheService.cacheOrders(_incomingOrders);
    notifyListeners();
  }

  Future<void> markOrderReadyForPickup(String orderId) async {
    final orderIdx = _incomingOrders.indexWhere((o) => o.id == orderId);
    if (orderIdx < 0) return;

    final updatedOrder = _incomingOrders[orderIdx].copyWith(
      status: OrderStatus.readyForPickup,
    );
    _incomingOrders[orderIdx] = updatedOrder;
    await _repository.updateOrder(updatedOrder);
    await _cacheService.cacheOrders(_incomingOrders);
    notifyListeners();
  }
}
