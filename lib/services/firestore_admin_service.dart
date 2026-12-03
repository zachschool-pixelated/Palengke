import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/order_model.dart';
import '../models/stall_model.dart';
import '../models/vendor_application_model.dart';

class FirestoreAdminService {
  FirestoreAdminService({
    this.firestore,
    this.storage,
  });

  final FirebaseFirestore? firestore;
  final FirebaseStorage? storage;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseStorage get _files => storage ?? FirebaseStorage.instance;

  Future<Uint8List?> downloadApplicationProof(String path) {
    return _files.ref(path).getData(10 * 1024 * 1024);
  }

  Future<VendorApplicationModel?> getApplication(String applicantId) async {
    final snapshot = await _db
        .collection('vendorApplications')
        .doc(applicantId)
        .get();
    if (!snapshot.exists) return null;
    return VendorApplicationModel.fromJson(snapshot.id, snapshot.data()!);
  }

  Future<List<VendorApplicationModel>> getApplications() async {
    final snapshot = await _db
        .collection('vendorApplications')
        .orderBy('submittedAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => VendorApplicationModel.fromJson(doc.id, doc.data()))
        .toList();
  }

  Future<void> submitApplication(VendorApplicationModel application) async {
    final applicationRef = _db
        .collection('vendorApplications')
        .doc(application.applicantId);
    final existing = await applicationRef.get();
    if (existing.exists) {
      throw StateError(
        'An application already exists for this account. Contact an admin for review.',
      );
    }
    await applicationRef.set(application.toJson());
  }

  Future<void> reviewApplication(
    VendorApplicationModel application, {
    required bool approve,
    required String note,
  }) async {
    final applicationRef = _db
        .collection('vendorApplications')
        .doc(application.id);
    final userRef = _db.collection('users').doc(application.applicantId);
    final stallRef = _db.collection('stalls').doc(application.applicantId);

    await _db.runTransaction((transaction) async {
      final current = await transaction.get(applicationRef);
      if (!current.exists ||
          current.data()?['status'] !=
              VendorApplicationStatus.pending.name) {
        throw StateError('This application has already been reviewed.');
      }

      final reviewData = <String, dynamic>{
        'status': approve
            ? VendorApplicationStatus.approved.name
            : VendorApplicationStatus.rejected.name,
        'reviewNote': note.trim(),
        'reviewedAt': DateTime.now().toIso8601String(),
      };

      transaction.update(applicationRef, reviewData);
      if (approve) {
        transaction.set(
          userRef,
          {
            'displayName': application.applicantName,
            'email': application.email,
            'phoneNumber': application.phoneNumber,
            'role': 'vendor',
            'stallId': application.applicantId,
            'accountStatus': 'active',
          },
          SetOptions(merge: true),
        );
        transaction.set(stallRef, {
          'id': application.applicantId,
          'vendorId': application.applicantId,
          'name': application.stallName,
          'section': application.section.name,
          'marketName': application.marketName,
          'city': application.city,
          'barangay': application.barangay,
          'isPriorityFeatured': false,
          'isOpen': true,
        });
      }
    });
  }

  Future<List<Map<String, dynamic>>> getUsers() async {
    final snapshot = await _db
        .collection('users')
        .orderBy('email')
        .get();
    return snapshot.docs
        .map((doc) => {...doc.data(), 'uid': doc.id})
        .toList();
  }

  Future<void> setUserSuspended(String uid, {required bool suspended}) {
    return _db.collection('users').doc(uid).update({
      'accountStatus': suspended ? 'suspended' : 'active',
    });
  }

  Future<List<StallModel>> getStalls() async {
    final snapshot = await _db.collection('stalls').get();
    return snapshot.docs
        .map((doc) => StallModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  Future<void> setStallOpen(String stallId, {required bool isOpen}) {
    return _db.collection('stalls').doc(stallId).update({'isOpen': isOpen});
  }

  Future<AdminReportSummary> getReportSummary() async {
    final snapshot = await _db.collection('orders').get();
    final orders = snapshot.docs
        .map((doc) => OrderModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
    return AdminReportSummary.fromOrders(orders);
  }
}

class AdminReportSummary {
  const AdminReportSummary({
    required this.orderCount,
    required this.completedOrders,
    required this.pendingOrders,
    required this.completedSales,
  });

  final int orderCount;
  final int completedOrders;
  final int pendingOrders;
  final double completedSales;

  factory AdminReportSummary.fromOrders(List<OrderModel> orders) {
    final completed = orders
        .where((order) => order.status == OrderStatus.completed)
        .toList();
    return AdminReportSummary(
      orderCount: orders.length,
      completedOrders: completed.length,
      pendingOrders: orders
          .where((order) => order.status != OrderStatus.completed)
          .length,
      completedSales: completed.fold(
        0,
        (total, order) => total + order.totalAmount,
      ),
    );
  }
}
