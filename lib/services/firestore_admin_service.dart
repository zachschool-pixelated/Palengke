import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/admin_audit_log_model.dart';
import '../models/order_model.dart';
import '../models/stall_model.dart';
import '../models/vendor_application_model.dart';

class FirestoreAdminService {
  FirestoreAdminService({
    this.firestore,
    this.auth,
  });

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => auth ?? FirebaseAuth.instance;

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

  Future<AdminOverviewSummary> getOverviewSummary() async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final startOfTomorrow = startOfDay.add(const Duration(days: 1));
    final vendorProfiles = _db
        .collection('users')
        .where('role', isEqualTo: 'vendor')
        .get();
    final counts = await Future.wait<int>([
      _db
          .collection('vendorApplications')
          .where('status', isEqualTo: VendorApplicationStatus.pending.name)
          .count()
          .get()
          .then((snapshot) => snapshot.count ?? 0),
      _db
          .collection('stalls')
          .where('isOpen', isEqualTo: true)
          .count()
          .get()
          .then((snapshot) => snapshot.count ?? 0),
      _db
          .collection('orders')
          .where(
            'createdAt',
            isGreaterThanOrEqualTo: startOfDay.toIso8601String(),
          )
          .where(
            'createdAt',
            isLessThan: startOfTomorrow.toIso8601String(),
          )
          .count()
          .get()
          .then((snapshot) => snapshot.count ?? 0),
    ]);
    final vendors = await vendorProfiles;
    return AdminOverviewSummary(
      pendingApplications: counts[0],
      activeVendors: vendors.docs
          .where((doc) => doc.data()['accountStatus'] != 'suspended')
          .length,
      openStalls: counts[1],
      ordersToday: counts[2],
    );
  }

  Future<List<AdminAuditLogModel>> getAdminAuditLogs() async {
    final snapshot = await _db
        .collection('adminAuditLogs')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .get();
    return snapshot.docs
        .map((doc) => AdminAuditLogModel.fromJson(doc.id, doc.data()))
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
    required bool documentsVerifiedManually,
  }) async {
    if (approve && !documentsVerifiedManually) {
      throw StateError(
        'Verify the applicant documents outside the app before approval.',
      );
    }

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
        if (approve) 'documentsVerifiedManually': true,
      };

      transaction.update(applicationRef, reviewData);
      transaction.set(
        _db.collection('adminAuditLogs').doc(),
        _auditEntry(
          action: approve
              ? 'vendor_application_approved'
              : 'vendor_application_rejected',
          targetType: 'vendor_application',
          targetId: application.applicantId,
          targetName: application.stallName,
          details: approve
              ? note.trim().isEmpty
                    ? 'Documents verified manually.'
                    : 'Documents verified manually. ${note.trim()}'
              : note.trim().isEmpty
              ? 'Application rejected.'
              : note.trim(),
        ),
      );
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
          'region': application.region,
          'province': application.province,
          'regionCode': application.regionCode,
          'provinceCode': application.provinceCode,
          'cityCode': application.cityCode,
          'barangayCode': application.barangayCode,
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

  Future<void> setUserSuspended(
    String uid, {
    required String targetName,
    required bool suspended,
  }) async {
    final userRef = _db.collection('users').doc(uid);
    final auditRef = _db.collection('adminAuditLogs').doc();
    await _db.runTransaction((transaction) async {
      final current = await transaction.get(userRef);
      if (!current.exists) throw StateError('User profile not found.');
      final nextStatus = suspended ? 'suspended' : 'active';
      if (current.data()?['accountStatus'] == nextStatus) {
        throw StateError(
          'This account is already ${suspended ? 'suspended' : 'active'}.',
        );
      }
      transaction.update(userRef, {'accountStatus': nextStatus});
      transaction.set(
        auditRef,
        _auditEntry(
          action: suspended ? 'user_suspended' : 'user_restored',
          targetType: 'user',
          targetId: uid,
          targetName: targetName,
          details: 'Account access ${suspended ? 'suspended' : 'restored'}.',
        ),
      );
    });
  }

  Future<List<StallModel>> getStalls() async {
    final snapshot = await _db.collection('stalls').get();
    return snapshot.docs
        .map((doc) => StallModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  Future<void> setStallOpen(
    String stallId, {
    required String targetName,
    required bool isOpen,
  }) async {
    final stallRef = _db.collection('stalls').doc(stallId);
    final auditRef = _db.collection('adminAuditLogs').doc();
    await _db.runTransaction((transaction) async {
      final current = await transaction.get(stallRef);
      if (!current.exists) throw StateError('Stall not found.');
      if (current.data()?['isOpen'] == isOpen) {
        throw StateError(
          'This stall is already ${isOpen ? 'open' : 'closed'}.',
        );
      }
      transaction.update(stallRef, {'isOpen': isOpen});
      transaction.set(
        auditRef,
        _auditEntry(
          action: isOpen ? 'stall_opened' : 'stall_closed',
          targetType: 'stall',
          targetId: stallId,
          targetName: targetName,
          details: 'Stall ${isOpen ? 'opened' : 'closed'}.',
        ),
      );
    });
  }

  Future<AdminReportSummary> getReportSummary() async {
    final snapshot = await _db.collection('orders').get();
    final orders = snapshot.docs
        .map((doc) => OrderModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
    return AdminReportSummary.fromOrders(orders);
  }

  Map<String, dynamic> _auditEntry({
    required String action,
    required String targetType,
    required String targetId,
    required String targetName,
    required String details,
  }) {
    final actor = _auth.currentUser;
    if (actor == null) {
      throw StateError('An authenticated admin is required for this action.');
    }
    return {
      'action': action,
      'actorUid': actor.uid,
      'actorEmail': actor.email ?? '',
      'targetType': targetType,
      'targetId': targetId,
      'targetName': targetName,
      'details': details,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class AdminOverviewSummary {
  const AdminOverviewSummary({
    required this.pendingApplications,
    required this.activeVendors,
    required this.openStalls,
    required this.ordersToday,
  });

  final int pendingApplications;
  final int activeVendors;
  final int openStalls;
  final int ordersToday;
}

class AdminStallSales {
  const AdminStallSales({
    required this.stallName,
    required this.orderCount,
    required this.sales,
  });

  final String stallName;
  final int orderCount;
  final double sales;
}

class AdminReportSummary {
  const AdminReportSummary({
    required this.orderCount,
    required this.completedOrders,
    required this.pendingOrders,
    required this.completedSales,
    this.serviceFeeRevenue = 0.0,
    this.paymentCounts = const {},
    this.topStalls = const [],
  });

  final int orderCount;
  final int completedOrders;
  final int pendingOrders;
  final double completedSales;
  final double serviceFeeRevenue;
  final Map<PaymentMethod, int> paymentCounts;
  final List<AdminStallSales> topStalls;

  double get completionRate =>
      orderCount == 0 ? 0.0 : completedOrders / orderCount;

  factory AdminReportSummary.fromOrders(List<OrderModel> orders) {
    final completed = orders
        .where((order) => order.status == OrderStatus.completed)
        .toList();
    final paymentCounts = <PaymentMethod, int>{};
    for (final order in orders) {
      paymentCounts[order.paymentMethod] =
          (paymentCounts[order.paymentMethod] ?? 0) + 1;
    }

    final stallBuckets =
        <String, ({String name, int count, double sales})>{};
    for (final order in completed) {
      final prev = stallBuckets[order.stallId];
      stallBuckets[order.stallId] = (
        name: order.stallName,
        count: (prev?.count ?? 0) + 1,
        sales: (prev?.sales ?? 0.0) + order.totalAmount,
      );
    }
    final topStalls =
        stallBuckets.values
            .map(
              (b) => AdminStallSales(
                stallName: b.name,
                orderCount: b.count,
                sales: b.sales,
              ),
            )
            .toList()
          ..sort((a, b) => b.sales.compareTo(a.sales));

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
      serviceFeeRevenue: completed.fold(
        0,
        (total, order) => total + order.serviceFee,
      ),
      paymentCounts: paymentCounts,
      topStalls: topStalls.take(5).toList(),
    );
  }
}
