import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:palengkego/app.dart';
import 'package:palengkego/core/routes/app_routes.dart';
import 'package:palengkego/models/order_item_model.dart';
import 'package:palengkego/models/order_model.dart';
import 'package:palengkego/models/product_model.dart';
import 'package:palengkego/services/firestore_admin_service.dart';
import 'package:palengkego/services/firebase_auth_service.dart';
import 'package:palengkego/services/market_repository.dart';

void main() {
  testWidgets('PalengkeGo opens with branded loading screen', (tester) async {
    await tester.pumpWidget(const PalengkeGoApp());

    expect(find.text('Loading...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('PalengkeGo opens the email and password login screen', (
    tester,
  ) async {
    final authGateway = _FakeAuthGateway();
    await tester.pumpWidget(
      PalengkeGoApp(
        authGateway: authGateway,
        marketRepository: InMemoryMarketRepository(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('PalengkeGo'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Shopper / Buyer'), findsNothing);
    expect(find.text('Market Vendor'), findsNothing);
    expect(find.text('Register Account'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'buyer@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(authGateway.lastSignedInEmail, 'buyer@example.com');
    expect(
      find.text('Search stall, wet market, or section...'),
      findsOneWidget,
    );
  });

  testWidgets('Forgot password sends a Firebase reset request for the email', (
    tester,
  ) async {
    final authGateway = _FakeAuthGateway();
    await tester.pumpWidget(
      PalengkeGoApp(
        authGateway: authGateway,
        marketRepository: InMemoryMarketRepository(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'buyer@example.com',
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();

    expect(authGateway.lastPasswordResetEmail, 'buyer@example.com');
    expect(
      find.text(
        'If an account exists for this email, a password reset link will be sent.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Google sign-in authenticates then opens the market board', (
    tester,
  ) async {
    final authGateway = _FakeAuthGateway();
    await tester.pumpWidget(
      PalengkeGoApp(
        authGateway: authGateway,
        marketRepository: InMemoryMarketRepository(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(authGateway.googleSignInCount, 1);
    expect(
      find.text('Search stall, wet market, or section...'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Google sign-in cancellation after account selection is visible',
    (tester) async {
      final authGateway = _FakeAuthGateway()
        ..googleSignInError = const GoogleSignInException(
          code: GoogleSignInExceptionCode.canceled,
          description: '[16] Account reauth failed.',
        );
      await tester.pumpWidget(
        PalengkeGoApp(
          authGateway: authGateway,
          marketRepository: InMemoryMarketRepository(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue with Google'));
      await tester.pump();

      expect(
        find.text('Google sign-in did not finish: [16] Account reauth failed.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Register Account opens the registration form', (tester) async {
    await tester.pumpWidget(PalengkeGoApp(authGateway: _FakeAuthGateway()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your PalengkeGo account'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.ensureVisible(find.text('Already have an account? Log In'));
    await tester.tap(find.text('Already have an account? Log In'));
    await tester.pumpAndSettle();
    expect(
      find.text('Email and password sign-in is not connected yet.'),
      findsNothing,
    );
    expect(find.text('Log In'), findsOneWidget);
  });

  testWidgets('Create Account registers the entered buyer details', (
    tester,
  ) async {
    final authGateway = _FakeAuthGateway();
    await tester.pumpWidget(
      PalengkeGoApp(
        authGateway: authGateway,
        marketRepository: InMemoryMarketRepository(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register Account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Jamie Buyer');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'buyer@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(authGateway.createdAccountDisplayName, 'Jamie Buyer');
    expect(authGateway.createdAccountEmail, 'buyer@example.com');
    expect(authGateway.createdAccountPassword, 'password123');
    expect(
      find.text('Search stall, wet market, or section...'),
      findsOneWidget,
    );
  });

  test('OrderModel computes subtotal and flat ₱5 service fee', () {
    final product = ProductModel(
      id: 'p1',
      stallId: 's1',
      name: 'Kamatis',
      unitLabel: 'kg',
      pricePerUnit: 85.0,
      stockCount: 10,
      updatedAt: DateTime(2026, 11, 16),
    );

    final order = OrderModel(
      id: 'ORD-1',
      buyerId: 'b1',
      buyerName: 'Juan',
      buyerPhone: '09171234567',
      stallId: 's1',
      stallName: 'Ate Maria',
      items: [OrderItemModel(product: product, quantity: 2)],
      pickupTimeLabel: '7:00 AM',
      paymentMethod: PaymentMethod.mobileWallet,
      createdAt: DateTime(2026, 11, 16),
    );

    expect(order.subtotal, 170.0);
    expect(order.serviceFee, 5.0);
    expect(order.totalAmount, 175.0);
  });

  test('Order packed-item state round-trips separately from order lines', () {
    final product = ProductModel(
      id: 'p1',
      stallId: 's1',
      name: 'Kamatis',
      unitLabel: 'kg',
      pricePerUnit: 85,
      stockCount: 10,
      updatedAt: DateTime(2026, 11, 16),
    );
    final order = OrderModel(
      id: 'ORD-1',
      buyerId: 'b1',
      buyerName: 'Juan',
      buyerPhone: '09171234567',
      stallId: 's1',
      stallName: 'Ate Maria',
      items: [OrderItemModel(product: product, quantity: 2)],
      pickupTimeLabel: '7:00 AM',
      paymentMethod: PaymentMethod.mobileWallet,
      createdAt: DateTime(2026, 11, 16),
    );

    final serialized = order.toJson();
    expect(serialized['productQuantities'], {'p1': 2});
    expect(
      OrderModel.fromJson({
        ...serialized,
        'packedItems': {'p1': true},
      }).allItemsPacked,
      isTrue,
    );
  });

  test('Signed-in destinations map to the correct app sections', () {
    expect(AppRoutes.homeFor(AuthDestination.buyer), AppRoutes.marketBoard);
    expect(
      AppRoutes.homeFor(AuthDestination.vendor),
      AppRoutes.vendorInventory,
    );
    expect(AppRoutes.homeFor(AuthDestination.admin), AppRoutes.adminDashboard);
  });

  test('Admin report summary totals only completed orders', () {
    final product = ProductModel(
      id: 'p1',
      stallId: 's1',
      name: 'Kamatis',
      unitLabel: 'kg',
      pricePerUnit: 85,
      stockCount: 10,
      updatedAt: DateTime(2026, 11, 16),
    );
    final completed = OrderModel(
      id: 'ORD-1',
      buyerId: 'b1',
      buyerName: 'Juan',
      buyerPhone: '09171234567',
      stallId: 's1',
      stallName: 'Ate Maria',
      items: [OrderItemModel(product: product, quantity: 2)],
      pickupTimeLabel: '7:00 AM',
      paymentMethod: PaymentMethod.mobileWallet,
      status: OrderStatus.completed,
      createdAt: DateTime(2026, 11, 16),
    );
    final pending = completed.copyWith(status: OrderStatus.pending);

    final summary = AdminReportSummary.fromOrders([completed, pending]);

    expect(summary.orderCount, 2);
    expect(summary.completedOrders, 1);
    expect(summary.pendingOrders, 1);
    expect(summary.completedSales, 175);
  });
}

class _FakeAuthGateway implements AuthGateway {
  bool hasUser = false;
  String? lastSignedInEmail;
  String? lastPasswordResetEmail;
  int googleSignInCount = 0;
  Object? googleSignInError;
  String? createdAccountDisplayName;
  String? createdAccountEmail;
  String? createdAccountPassword;

  @override
  Future<void> createAccount({
    required String displayName,
    required String email,
    required String password,
  }) async {
    hasUser = true;
    createdAccountDisplayName = displayName;
    createdAccountEmail = email;
    createdAccountPassword = password;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    lastPasswordResetEmail = email;
  }

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    hasUser = true;
    lastSignedInEmail = email;
  }

  @override
  Future<bool> signInWithGoogle() async {
    googleSignInCount++;
    if (googleSignInError != null) throw googleSignInError!;
    hasUser = true;
    return true;
  }

  @override
  Future<AuthDestination> getDestination() async => AuthDestination.buyer;

  @override
  Future<bool> hasSignedInUser() async => hasUser;

  @override
  Future<String?> getVendorStallId() async => null;

  @override
  Future<void> signOut() async {
    hasUser = false;
  }
}
