import 'package:flutter_test/flutter_test.dart';
import 'package:palengkego/controllers/vendor_controller.dart';
import 'package:palengkego/models/order_item_model.dart';
import 'package:palengkego/models/order_model.dart';
import 'package:palengkego/models/product_model.dart';
import 'package:palengkego/services/local_cache_service.dart';
import 'package:palengkego/services/market_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingUpdateRepository extends InMemoryMarketRepository {
  @override
  Future<void> updateOrder(OrderModel updatedOrder) async {
    throw Exception('Network unavailable');
  }
}

void main() {
  test(
    'VendorController rolls back order state and sets loadError when updateOrder fails',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = _FailingUpdateRepository();
      final order = OrderModel(
        id: 'ORD-ROLLBACK-1',
        buyerId: 'buyer-1',
        buyerName: 'Juan Dela Cruz',
        buyerPhone: '09171234567',
        stallId: 'stall-1',
        stallName: "Ate Maria's Fresh Gulay",
        items: [
          OrderItemModel(
            product: ProductModel(
              id: 'prod-1',
              stallId: 'stall-1',
              name: 'Kangkong',
              unitLabel: 'bundle',
              pricePerUnit: 20,
              stockCount: 10,
              updatedAt: DateTime(2026, 1, 1),
            ),
            quantity: 2,
          ),
        ],
        pickupTimeLabel: '7:00 AM',
        paymentMethod: PaymentMethod.cashOnPickup,
        createdAt: DateTime(2026, 1, 1),
      );
      await repository.placeOrder(order);

      final controller = VendorController(
        repository: repository,
        cacheService: LocalCacheService(),
      );
      await controller.loadVendorWorkspace('stall-1');

      final packed = await controller.toggleOrderItemPacked(
        orderId: order.id,
        itemIndex: 0,
        isPacked: true,
      );
      expect(packed, isFalse);
      final afterPacked = controller.incomingOrders.firstWhere(
        (o) => o.id == order.id,
      );
      expect(afterPacked.status, OrderStatus.pending);
      expect(afterPacked.items.single.isPacked, isFalse);
      expect(controller.loadError, contains('Network unavailable'));

      final ready = await controller.markOrderReady(order.id);
      expect(ready, isFalse);
      final afterReady = controller.incomingOrders.firstWhere(
        (o) => o.id == order.id,
      );
      expect(afterReady.status, OrderStatus.pending);
      expect(controller.loadError, contains('Network unavailable'));
    },
  );
}
