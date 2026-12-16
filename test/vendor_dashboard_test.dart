import 'package:flutter_test/flutter_test.dart';
import 'package:palengkego/models/order_item_model.dart';
import 'package:palengkego/models/order_model.dart';
import 'package:palengkego/models/product_model.dart';
import 'package:palengkego/views/vendor/vendor_dashboard_view.dart';

void main() {
  test('VendorAnalyticsSummary computes sales, top items, and low stock', () {
    final now = DateTime(2026, 12, 15, 9, 0);
    final kangkong = ProductModel(
      id: 'p1',
      stallId: 's1',
      name: 'Kangkong',
      unitLabel: 'bundle',
      pricePerUnit: 20,
      stockCount: 3,
      updatedAt: now,
    );
    final kamatis = ProductModel(
      id: 'p2',
      stallId: 's1',
      name: 'Kamatis',
      unitLabel: 'kg',
      pricePerUnit: 80,
      stockCount: 15,
      updatedAt: now,
    );

    final orders = [
      OrderModel(
        id: 'ORD-1001',
        buyerId: 'b1',
        buyerName: 'Juan',
        buyerPhone: '09171234567',
        stallId: 's1',
        stallName: 'Stall 1',
        items: [
          OrderItemModel(product: kangkong, quantity: 3),
          OrderItemModel(product: kamatis, quantity: 1),
        ],
        pickupTimeLabel: '7:00 AM',
        paymentMethod: PaymentMethod.cashOnPickup,
        status: OrderStatus.completed,
        createdAt: now,
      ),
      OrderModel(
        id: 'ORD-1002',
        buyerId: 'b2',
        buyerName: 'Maria',
        buyerPhone: '09171234568',
        stallId: 's1',
        stallName: 'Stall 1',
        items: [OrderItemModel(product: kangkong, quantity: 2)],
        pickupTimeLabel: '',
        paymentMethod: PaymentMethod.cashOnDelivery,
        status: OrderStatus.pending,
        createdAt: DateTime(2026, 12, 14, 9, 0),
      ),
    ];

    final summary = VendorAnalyticsSummary.fromWorkspace(
      inventory: [kangkong, kamatis],
      orders: orders,
      now: now,
    );

    expect(summary.todaySales, 145.0);
    expect(summary.completedSales, 145.0);
    expect(summary.ordersToPack, 1);
    expect(summary.lowStockProducts.map((p) => p.id), ['p1']);
    expect(summary.topItems.first.name, 'Kangkong');
    expect(summary.topItems.first.unitsSold, 5);
    expect(summary.paymentCounts[PaymentMethod.cashOnPickup], 1);
    expect(summary.paymentCounts[PaymentMethod.cashOnDelivery], 1);
  });
}
