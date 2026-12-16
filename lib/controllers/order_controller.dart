import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../models/order_item_model.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../models/stall_model.dart';
import '../models/user_model.dart';
import '../services/local_cache_service.dart';
import '../services/market_repository.dart';

/// MVC Controller managing the buyer's basket, pickup schedule, and checkout.
class OrderController extends ChangeNotifier {
  OrderController({
    required this._repository,
    required this._cacheService,
  });

  final MarketRepository _repository;
  final LocalCacheService _cacheService;
  final Random _random = Random();

  StallModel? _activeStall;
  final List<OrderItemModel> _cartItems = [];
  String _selectedPickupTime = AppConstants.pickupTimeSlots[2]; // 7:00 AM
  PaymentMethod _paymentMethod = PaymentMethod.mobileWallet;
  OrderModel? _lastConfirmedOrder;
  bool _isSubmitting = false;

  StallModel? get activeStall => _activeStall;
  List<OrderItemModel> get cartItems => List.unmodifiable(_cartItems);
  String get selectedPickupTime => _selectedPickupTime;
  PaymentMethod get paymentMethod => _paymentMethod;
  OrderModel? get lastConfirmedOrder => _lastConfirmedOrder;
  bool get isSubmitting => _isSubmitting;

  int get totalItemCount =>
      _cartItems.fold(0, (sum, item) => sum + item.quantity);

  /// Returns the current basket quantity for [productId], or 0 if absent.
  int quantityForProduct(String productId) {
    for (final item in _cartItems) {
      if (item.product.id == productId) return item.quantity;
    }
    return 0;
  }

  double get subtotal =>
      _cartItems.fold(0.0, (sum, item) => sum + item.lineTotal);

  double get serviceFee =>
      _cartItems.isEmpty ? 0.0 : AppConstants.serviceFeePhp;

  double get totalAmount => subtotal + serviceFee;

  /// Adds an item to the cart. Resets cart if switching to a different stall.
  void addToCart(StallModel stall, ProductModel product) {
    if (!product.isAvailable) return;

    if (_activeStall != null && _activeStall!.id != stall.id) {
      _cartItems.clear();
    }
    _activeStall = stall;

    final existingIdx =
        _cartItems.indexWhere((item) => item.product.id == product.id);
    if (existingIdx >= 0) {
      final current = _cartItems[existingIdx];
      if (current.quantity < product.stockCount) {
        _cartItems[existingIdx] =
            current.copyWith(quantity: current.quantity + 1);
      }
    } else {
      _cartItems.add(OrderItemModel(product: product, quantity: 1));
    }
    notifyListeners();
  }

  void updateQuantity(String productId, int delta) {
    final idx = _cartItems.indexWhere((item) => item.product.id == productId);
    if (idx < 0) return;

    final current = _cartItems[idx];
    final nextQty = current.quantity + delta;
    if (nextQty <= 0) {
      _cartItems.removeAt(idx);
      if (_cartItems.isEmpty) _activeStall = null;
    } else if (nextQty <= current.product.stockCount) {
      _cartItems[idx] = current.copyWith(quantity: nextQty);
    }
    notifyListeners();
  }

  void setPickupTime(String slot) {
    _selectedPickupTime = slot;
    notifyListeners();
  }

  void setPaymentMethod(PaymentMethod method) {
    _paymentMethod = method;
    notifyListeners();
  }

  void clearCart() {
    _cartItems.clear();
    _activeStall = null;
    notifyListeners();
  }

  Future<OrderModel?> submitPreOrder(
    UserModel buyer, {
    String? deliveryAddress,
    String? deliveryPhone,
  }) async {
    if (_cartItems.isEmpty || _activeStall == null) return null;
    final trimmedAddress = deliveryAddress?.trim() ?? '';
    final trimmedPhone = deliveryPhone?.trim() ?? '';
    if (_paymentMethod.isDelivery &&
        (trimmedAddress.isEmpty || trimmedPhone.isEmpty)) {
      throw ArgumentError(
        'Enter a delivery address and contact phone number.',
      );
    }

    _isSubmitting = true;
    notifyListeners();
    try {
      final order = OrderModel(
        id: 'ORD-${DateTime.now().millisecondsSinceEpoch}-${_random.nextInt(9000) + 1000}',
        buyerId: buyer.id,
        buyerName: buyer.name,
        buyerPhone: _paymentMethod.isDelivery
            ? trimmedPhone
            : buyer.phoneNumber,
        stallId: _activeStall!.id,
        stallName: _activeStall!.name,
        items: List<OrderItemModel>.from(_cartItems),
        pickupTimeLabel: _paymentMethod.isDelivery ? '' : _selectedPickupTime,
        paymentMethod: _paymentMethod,
        deliveryAddress: _paymentMethod.isDelivery ? trimmedAddress : null,
        createdAt: DateTime.now(),
      );

      await _repository.placeOrder(order);
      await _cacheService.saveLastPickupStub(order);
      final known = await _cacheService.loadKnownOrderStatuses(buyer.id);
      known[order.id] = order.status.name;
      await _cacheService.saveKnownOrderStatuses(buyer.id, known);

      _lastConfirmedOrder = order;
      _cartItems.clear();
      _activeStall = null;
      return order;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Stream<OrderModel?> watchOrder(String orderId) =>
      _repository.watchOrder(orderId);

  Stream<List<OrderModel>> watchOrdersForBuyer(String buyerId) =>
      _repository.watchOrdersForBuyer(buyerId);

  Future<void> syncLastConfirmedOrder(OrderModel updated) async {
    if (_lastConfirmedOrder?.id == updated.id &&
        _lastConfirmedOrder?.status == updated.status) {
      return;
    }
    _lastConfirmedOrder = updated;
    await _cacheService.saveLastPickupStub(updated);
    notifyListeners();
  }

  Future<void> loadLastPickupStub() async {
    _lastConfirmedOrder = await _cacheService.loadLastPickupStub();
    notifyListeners();
  }

  Future<void> resetSession() async {
    _cartItems.clear();
    _activeStall = null;
    _lastConfirmedOrder = null;
    await _cacheService.clearUserSessionCache();
    notifyListeners();
  }
}
