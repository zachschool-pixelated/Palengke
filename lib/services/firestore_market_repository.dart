import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/order_model.dart';
import '../models/product_model.dart';
import '../models/stall_model.dart';
import 'market_repository.dart';

class FirestoreMarketRepository implements MarketRepository {
  FirestoreMarketRepository({this.firestore});

  final FirebaseFirestore? firestore;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<StallModel>> getStalls() async {
    final snapshot = await _db.collection('stalls').get();
    final stalls = snapshot.docs
        .map((doc) => StallModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
    stalls.sort((a, b) {
      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
      if (a.isPriorityFeatured == b.isPriorityFeatured) {
        return a.name.compareTo(b.name);
      }
      return a.isPriorityFeatured ? -1 : 1;
    });
    return stalls;
  }

  @override
  Future<List<ProductModel>> getProductsForStall(String stallId) async {
    final snapshot = await _db
        .collection('products')
        .where('stallId', isEqualTo: stallId)
        .get();
    return snapshot.docs
        .map((doc) => ProductModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<void> upsertProduct(ProductModel product) async {
    await _db
        .collection('products')
        .doc(product.id)
        .set(product.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await _db.collection('products').doc(productId).delete();
  }

  @override
  Future<void> placeOrder(OrderModel order) async {
    final orderRef = _db.collection('orders').doc(order.id);
    await _db.runTransaction((transaction) async {
      final existingOrder = await transaction.get(orderRef);
      if (existingOrder.exists) {
        throw StateError('This order has already been submitted.');
      }

      final stallRef = _db.collection('stalls').doc(order.stallId);
      final stallSnapshot = await transaction.get(stallRef);
      if (!stallSnapshot.exists || stallSnapshot.data()?['isOpen'] == false) {
        throw StateError('This stall is closed and cannot accept orders.');
      }

      final productRefs = order.items
          .map((item) => _db.collection('products').doc(item.product.id))
          .toList();
      final productSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final productRef in productRefs) {
        productSnapshots.add(await transaction.get(productRef));
      }

      for (var index = 0; index < order.items.length; index++) {
        final item = order.items[index];
        final product = productSnapshots[index];
        if (!product.exists) {
          throw StateError('${item.product.name} is no longer available.');
        }
        final data = product.data()!;
        final currentStock = (data['stockCount'] as num).toInt();
        if (data['stallId'] != order.stallId ||
            item.product.stallId != order.stallId ||
            currentStock < item.quantity) {
          throw StateError(
            'Stock changed for ${item.product.name}. Please review your basket.',
          );
        }
      }

      transaction.set(orderRef, order.toJson());
      for (var index = 0; index < order.items.length; index++) {
        final product = productSnapshots[index].data()!;
        final currentStock = (product['stockCount'] as num).toInt();
        transaction.update(productRefs[index], {
          'stockCount': currentStock - order.items[index].quantity,
          'updatedAt': DateTime.now().toIso8601String(),
          'lastOrderId': order.id,
        });
      }
    });
  }

  @override
  Future<List<OrderModel>> getOrdersForStall(String stallId) async {
    final snapshot = await _db
        .collection('orders')
        .where('stallId', isEqualTo: stallId)
        .get();
    return _parseAndSortOrders(snapshot.docs);
  }

  @override
  Stream<List<OrderModel>> watchOrdersForStall(String stallId) {
    return _db
        .collection('orders')
        .where('stallId', isEqualTo: stallId)
        .snapshots()
        .map((snapshot) => _parseAndSortOrders(snapshot.docs));
  }

  @override
  Stream<List<OrderModel>> watchOrdersForBuyer(String buyerId) {
    return _db
        .collection('orders')
        .where('buyerId', isEqualTo: buyerId)
        .snapshots()
        .map((snapshot) => _parseAndSortOrders(snapshot.docs));
  }

  @override
  Stream<OrderModel?> watchOrder(String orderId) {
    return _db.collection('orders').doc(orderId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      return OrderModel.fromJson({...snapshot.data()!, 'id': snapshot.id});
    });
  }

  List<OrderModel> _parseAndSortOrders(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final orders = docs
        .map((doc) => OrderModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  @override
  Future<void> updateOrder(OrderModel updatedOrder) async {
    await _db.collection('orders').doc(updatedOrder.id).update({
      'status': updatedOrder.status.name,
      'packedItems': {
        for (final item in updatedOrder.items)
          if (item.isPacked) item.product.id: true,
      },
    });
  }
}
