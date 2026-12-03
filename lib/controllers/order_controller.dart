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

  Future<OrderModel?> submitPreOrder(UserModel buyer) async {
    if (_cartItems.isEmpty || _activeStall == null) return null;

    _isSubmitting = true;
    notifyListeners();
    try {
      final order = OrderModel(
        id: 'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        buyerId: buyer.id,
        buyerName: buyer.name,
        buyerPhone: buyer.phoneNumber,
        stallId: _activeStall!.id,
        stallName: _activeStall!.name,
        items: List<OrderItemModel>.from(_cartItems),
        pickupTimeLabel: _selectedPickupTime,
        paymentMethod: _paymentMethod,
        createdAt: DateTime.now(),
      );

      await _repository.placeOrder(order);
      await _cacheService.saveLastPickupStub(order);

      _lastConfirmedOrder = order;
      _cartItems.clear();
      _activeStall = null;
      return order;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> loadLastPickupStub() async {
    _lastConfirmedOrder = await _cacheService.loadLastPickupStub();
    notifyListeners();
  }
}
