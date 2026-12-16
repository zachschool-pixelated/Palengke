import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:palengkego/app.dart';
import 'package:palengkego/controllers/order_controller.dart';
import 'package:palengkego/controllers/stall_board_controller.dart';
import 'package:palengkego/controllers/vendor_controller.dart';
import 'package:palengkego/core/routes/app_routes.dart';
import 'package:palengkego/core/theme/app_theme.dart';
import 'package:palengkego/models/admin_audit_log_model.dart';
import 'package:palengkego/models/market_location_model.dart';
import 'package:palengkego/models/order_item_model.dart';
import 'package:palengkego/models/order_model.dart';
import 'package:palengkego/models/product_model.dart';
import 'package:palengkego/models/user_model.dart';
import 'package:palengkego/models/vendor_application_model.dart';
import 'package:palengkego/services/local_cache_service.dart';
import 'package:palengkego/services/firestore_admin_service.dart';
import 'package:palengkego/services/firebase_auth_service.dart';
import 'package:palengkego/services/market_repository.dart';
import 'package:palengkego/services/notification_service.dart';
import 'package:palengkego/services/psgc_api_service.dart';
import 'package:palengkego/services/stall_image_service.dart';
import 'package:palengkego/views/admin/admin_dashboard_view.dart';
import 'package:palengkego/views/buyer/buyer_orders_view.dart';
import 'package:palengkego/views/buyer/cart_checkout_view.dart';
import 'package:palengkego/views/buyer/market_board_view.dart';
import 'package:palengkego/views/buyer/order_confirmation_view.dart';
import 'package:palengkego/views/profile/profile_view.dart';
import 'package:palengkego/views/buyer/stall_detail_view.dart';
import 'package:palengkego/views/vendor/vendor_inventory_view.dart';
import 'package:palengkego/views/vendor/vendor_packing_checklist_view.dart';
import 'package:palengkego/views/widgets/stall_card.dart';
import 'package:palengkego/views/widgets/stall_image_view.dart';
import 'package:palengkego/views/widgets/product_price_card.dart';
import 'package:palengkego/models/stall_model.dart';
import 'package:palengkego/views/admin/widgets/admin_search.dart';

void main() {
  test('admin search matches terms without case or surrounding whitespace', () {
    expect(adminSearchMatches('  TAGUM ', ['Davao', 'City of Tagum']), isTrue);
    expect(adminSearchMatches('seafood', ['Fresh vegetables']), isFalse);
    expect(adminSearchMatches('  ', ['Any value']), isTrue);
  });

  test('admin audit log parses Firestore date values', () {
    final createdAt = DateTime.utc(2026, 12, 4, 12);
    final log = AdminAuditLogModel.fromJson('log-1', {
      'action': 'user_suspended',
      'actorUid': 'admin-1',
      'actorEmail': 'admin@example.com',
      'targetType': 'user',
      'targetId': 'user-1',
      'targetName': 'Market User',
      'details': 'Account access suspended.',
      'createdAt': createdAt.toIso8601String(),
    });

    expect(log.id, 'log-1');
    expect(log.createdAt, createdAt);
    expect(log.targetName, 'Market User');
  });

  test('vendor application preserves PSGC address selections', () {
    final application = VendorApplicationModel(
      id: 'vendor-1',
      applicantId: 'vendor-1',
      applicantName: 'Market Vendor',
      email: 'vendor@example.com',
      phoneNumber: '09123456789',
      stallName: 'Fresh Produce',
      section: MarketSection.vegetables,
      marketName: 'Central Market',
      region: 'Region XI (Davao Region)',
      province: 'Davao del Sur',
      city: 'City of Davao',
      barangay: 'Agdao',
      regionCode: '1100000000',
      provinceCode: '1102400000',
      cityCode: '1130700000',
      barangayCode: '1130700002',
      businessDescription: 'Fresh vegetables',
      status: VendorApplicationStatus.pending,
      submittedAt: DateTime(2026, 1, 1),
    );

    final restored = VendorApplicationModel.fromJson(
      application.id,
      application.toJson(),
    );

    expect(restored.region, application.region);
    expect(restored.province, application.province);
    expect(restored.regionCode, application.regionCode);
    expect(restored.provinceCode, application.provinceCode);
    expect(restored.cityCode, application.cityCode);
    expect(restored.barangayCode, application.barangayCode);
    expect(application.toJson().containsKey('idProofPath'), isFalse);
    expect(application.toJson().containsKey('stallProofPath'), isFalse);

    final oldJson = application.toJson()
      ..removeWhere(
        (key, _) => [
          'region',
          'province',
          'regionCode',
          'provinceCode',
          'cityCode',
          'barangayCode',
        ].contains(key),
      );
    final oldApplication = VendorApplicationModel.fromJson(
      application.id,
      oldJson,
    );
    expect(oldApplication.region, isEmpty);
    expect(oldApplication.province, isEmpty);
    expect(oldApplication.cityCode, isEmpty);
  });

  test(
    'vendor application cannot be approved without manual verification',
    () async {
      final application = VendorApplicationModel(
        id: 'vendor-1',
        applicantId: 'vendor-1',
        applicantName: 'Market Vendor',
        email: 'vendor@example.com',
        phoneNumber: '09123456789',
        stallName: 'Fresh Produce',
        section: MarketSection.vegetables,
        marketName: 'Central Market',
        city: 'City of Davao',
        barangay: 'Agdao',
        businessDescription: 'Fresh vegetables',
        status: VendorApplicationStatus.pending,
        submittedAt: DateTime(2026, 1, 1),
      );

      await expectLater(
        FirestoreAdminService().reviewApplication(
          application,
          approve: true,
          note: '',
          documentsVerifiedManually: false,
        ),
        throwsA(isA<StateError>()),
      );
    },
  );

  testWidgets('stalls without an image use their section sample image', (
    tester,
  ) async {
    const stall = StallModel(
      id: 'stall-test',
      vendorId: 'vendor-test',
      name: 'Test seafood stall',
      section: MarketSection.seafood,
      marketName: 'Test market',
      city: 'Davao',
      barangay: 'Agdao',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(height: 190, child: StallImageView(stall: stall)),
      ),
    );
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<AssetImage>());
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/stalls/seafood.png',
    );
  });

  testWidgets('stall card shows a tap cue and keeps its address close', (
    tester,
  ) async {
    const stall = StallModel(
      id: 'stall-test',
      vendorId: 'vendor-test',
      name: 'Test seafood stall',
      section: MarketSection.seafood,
      marketName: 'Test market',
      city: 'Davao',
      barangay: 'Agdao',
    );

    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 180,
              height: 260,
              child: StallCard(stall: stall, onTap: () => tapped = true),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final category = tester.getRect(find.text('Seafood'));
    final address = tester.getRect(find.text('Test market'));
    expect(address.top - category.bottom, lessThan(12));
    expect(find.text('View stall'), findsOneWidget);

    await tester.tap(find.text('View stall'));
    expect(tapped, isTrue);
  });

  testWidgets('product card button fits beside product details', (
    tester,
  ) async {
    final product = ProductModel(
      id: 'product-test',
      stallId: 'stall-test',
      name: 'Fresh tomatoes',
      unitLabel: 'kg',
      pricePerUnit: 85,
      stockCount: 12,
      updatedAt: DateTime(2026, 12, 14),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListView(
            children: [ProductPriceCard(product: product, onAddToCart: () {})],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('product card displays an uploaded product photo', (
    tester,
  ) async {
    final product = ProductModel(
      id: 'product-with-image',
      stallId: 'stall-test',
      name: 'Fresh tomatoes',
      unitLabel: 'kg',
      pricePerUnit: 85,
      stockCount: 12,
      updatedAt: DateTime(2026, 12, 14),
      imageUrl: 'https://res.cloudinary.com/smbcus4l/image/upload/tomatoes.jpg',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListView(
            children: [ProductPriceCard(product: product, onAddToCart: () {})],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is NetworkImage,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('closed stalls show status and block pre-orders', (tester) async {
    final repository = InMemoryMarketRepository();
    const closedStall = StallModel(
      id: 'closed-stall',
      vendorId: 'vendor-test',
      name: 'Closed test stall',
      section: MarketSection.meat,
      marketName: 'Test market',
      city: 'Davao',
      barangay: 'Agdao',
      isOpen: false,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => StallBoardController(
              repository: repository,
              psgcApiService: _FakePsgcApiService(),
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => OrderController(
              repository: repository,
              cacheService: LocalCacheService(),
            ),
          ),
        ],
        child: const MaterialApp(home: StallDetailView(stall: closedStall)),
      ),
    );
    await tester.pump();

    expect(find.text('Temporarily closed'), findsOneWidget);
    expect(
      find.text('This stall is closed and is not accepting pre-orders.'),
      findsOneWidget,
    );
    expect(find.text('Pre-Order'), findsNothing);
  });

  testWidgets('only buyers can apply to become vendors from the market board', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final buyerGateway = _FakeAuthGateway();
    await tester.pumpWidget(_marketBoardApp(buyerGateway));
    await tester.pump();

    expect(find.byTooltip('Apply as a Vendor'), findsOneWidget);

    final adminGateway = _FakeAuthGateway()
      ..destination = AuthDestination.admin;
    await tester.pumpWidget(_marketBoardApp(adminGateway));
    await tester.pump();

    expect(find.byTooltip('Apply as a Vendor'), findsNothing);
  });

  testWidgets('PalengkeGo opens with branded loading screen', (tester) async {
    await tester.pumpWidget(const PalengkeGoApp());

    expect(find.text('Loading...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('PalengkeGo stays light when Android requests dark mode', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(
      PalengkeGoApp(
        authGateway: _FakeAuthGateway(),
        marketRepository: InMemoryMarketRepository(),
      ),
    );
    await tester.pump();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
    expect(app.darkTheme, isNull);
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.light,
    );
  });

  testWidgets('vendor can see stall photo and inventory controls', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const stall = StallModel(
      id: 'stall-1',
      vendorId: 'vendor-1',
      name: "Ate Maria's Fresh Gulay",
      section: MarketSection.vegetables,
      marketName: 'Bankerohan Public Market',
      city: 'City of Davao',
      barangay: 'Poblacion District (Bankerohan)',
    );
    final repository = InMemoryMarketRepository();
    final authGateway = _FakeAuthGateway()..vendorStallId = stall.id;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthGateway>.value(value: authGateway),
          Provider<StallImageService>.value(
            value: _FakeStallImageService(stall),
          ),
          ChangeNotifierProvider(
            create: (_) => VendorController(
              repository: repository,
              cacheService: LocalCacheService(),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          themeMode: ThemeMode.light,
          home: const VendorInventoryView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stall Photo'), findsOneWidget);
    expect(find.text('Add photo'), findsOneWidget);
    expect(find.text('Post Morning Item'), findsOneWidget);
    expect(find.text('Product photo (optional)'), findsOneWidget);
    expect(find.text('Add product photo'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Current Stall Inventory'), findsOneWidget);
  });

  testWidgets('admin can open every dashboard section', (tester) async {
    final authGateway = _FakeAuthGateway()..destination = AuthDestination.admin;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthGateway>.value(value: authGateway),
          Provider<FirestoreAdminService>.value(
            value: _FakeFirestoreAdminService(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          themeMode: ThemeMode.light,
          home: const AdminDashboardView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin • Overview'), findsOneWidget);
    for (final entry in {
      'Pending applications': 'Applications',
      'Active vendors': 'Users',
      'Open stalls': 'Stalls',
      'Orders today': 'Reports',
    }.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.text('Admin • ${entry.value}'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
    }

    for (final entry in {
      'Apps': 'Applications',
      'Users': 'Users',
      'Stalls': 'Stalls',
      'Reports': 'Reports',
      'Activity': 'Activity',
    }.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.text('Admin • ${entry.value}'), findsOneWidget);
    }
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

  test('ProductModel preserves an optional image URL in its JSON', () {
    final product = ProductModel(
      id: 'product-with-image',
      stallId: 'stall-test',
      name: 'Fresh tomatoes',
      unitLabel: 'kg',
      pricePerUnit: 85,
      stockCount: 12,
      updatedAt: DateTime(2026, 12, 14),
      imageUrl: 'https://res.cloudinary.com/smbcus4l/image/upload/tomatoes.jpg',
    );

    expect(ProductModel.fromJson(product.toJson()).imageUrl, product.imageUrl);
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
      AppRoutes.vendorDashboard,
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

  test('COD orders validate delivery details and transition to Out for Delivery', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = InMemoryMarketRepository();
    final cacheService = LocalCacheService();
    final stalls = await repository.getStalls();
    final stall = stalls.first;
    final products = await repository.getProductsForStall(stall.id);

    final orderCtrl = OrderController(
      repository: repository,
      cacheService: cacheService,
    );
    orderCtrl.addToCart(stall, products.first);
    orderCtrl.setPaymentMethod(PaymentMethod.cashOnDelivery);

    const buyer = UserModel(
      id: 'buyer-cod-1',
      name: 'Juan Buyer',
      phoneNumber: '',
      role: UserRole.buyer,
    );

    await expectLater(
      orderCtrl.submitPreOrder(
        buyer,
        deliveryAddress: '',
        deliveryPhone: '',
      ),
      throwsArgumentError,
    );

    final submitted = await orderCtrl.submitPreOrder(
      buyer,
      deliveryAddress: '123 Bolton St, Davao City',
      deliveryPhone: '09171234567',
    );
    expect(submitted, isNotNull);
    expect(submitted!.isCashOnDelivery, isTrue);
    expect(submitted.deliveryAddress, '123 Bolton St, Davao City');
    expect(submitted.buyerPhone, '09171234567');
    expect(submitted.readyStatus, OrderStatus.outForDelivery);

    final restored = OrderModel.fromJson(submitted.toJson());
    expect(restored.paymentMethod, PaymentMethod.cashOnDelivery);
    expect(restored.deliveryAddress, '123 Bolton St, Davao City');

    final vendorCtrl = VendorController(
      repository: repository,
      cacheService: cacheService,
    );
    addTearDown(vendorCtrl.dispose);
    await vendorCtrl.loadVendorWorkspace(stall.id);
    await vendorCtrl.toggleOrderItemPacked(
      orderId: submitted.id,
      itemIndex: 0,
      isPacked: true,
    );
    await vendorCtrl.markOrderReady(submitted.id);

    final updated = vendorCtrl.incomingOrders.firstWhere(
      (o) => o.id == submitted.id,
    );
    expect(updated.status, OrderStatus.outForDelivery);
  });

  testWidgets('Vendor checklist shows Out for Delivery for COD orders', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = InMemoryMarketRepository();
    final stalls = await repository.getStalls();
    final stall = stalls.first;
    final products = await repository.getProductsForStall(stall.id);
    final codOrder = OrderModel(
      id: 'ORD-COD-1',
      buyerId: 'buyer-1',
      buyerName: 'Maria COD',
      buyerPhone: '09181112222',
      stallId: stall.id,
      stallName: stall.name,
      items: [OrderItemModel(product: products.first, quantity: 1)],
      pickupTimeLabel: '',
      paymentMethod: PaymentMethod.cashOnDelivery,
      deliveryAddress: '456 San Pedro St, Davao',
      createdAt: DateTime(2026, 12, 14),
    );
    await repository.placeOrder(codOrder);

    final authGateway = _FakeAuthGateway()
      ..destination = AuthDestination.vendor
      ..vendorStallId = stall.id;
    final vendorController = VendorController(
      repository: repository,
      cacheService: LocalCacheService(),
    );
    addTearDown(vendorController.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthGateway>.value(value: authGateway),
          ChangeNotifierProvider.value(value: vendorController),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const VendorPackingChecklistView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('456 San Pedro St, Davao'), findsOneWidget);
    expect(find.text('Mark Out for Delivery'), findsOneWidget);

    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark Out for Delivery'));
    await tester.pumpAndSettle();

    expect(find.text('Out for Delivery'), findsOneWidget);
    expect(find.text('Customer Notified (Out for Delivery)'), findsOneWidget);
    expect(find.text('Mark as Delivered'), findsOneWidget);
  });

  testWidgets('Buyer COD checkout collects address and updates live stub', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = InMemoryMarketRepository();
    final cacheService = LocalCacheService();
    final stalls = await repository.getStalls();
    final stall = stalls.first;
    final products = await repository.getProductsForStall(stall.id);
    final orderCtrl = OrderController(
      repository: repository,
      cacheService: cacheService,
    );
    orderCtrl.addToCart(stall, products.first);

    const buyer = UserModel(
      id: 'buyer-ui-1',
      name: 'Juan Buyer',
      phoneNumber: '09170001111',
      role: UserRole.buyer,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: orderCtrl)],
        child: MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.orderConfirmation) {
              return MaterialPageRoute(
                builder: (_) => OrderConfirmationView(
                  order: settings.arguments as OrderModel,
                ),
              );
            }
            return null;
          },
          home: const CartCheckoutView(buyerOverride: buyer),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select Morning Pickup Time'), findsOneWidget);

    await tester.ensureVisible(find.text('Cash on Delivery (COD)'));
    await tester.tap(find.text('Cash on Delivery (COD)'));
    await tester.pumpAndSettle();

    expect(find.text('Select Morning Pickup Time'), findsNothing);
    expect(find.text('Delivery Details'), findsOneWidget);
    expect(find.text('Confirm COD Order'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Delivery Address'),
      '789 Matina Crossing, Davao',
    );
    await tester.ensureVisible(find.text('Confirm COD Order'));
    await tester.tap(find.text('Confirm COD Order'));
    await tester.pumpAndSettle();

    expect(find.text('COD Order Placed!'), findsOneWidget);
    expect(
      find.text('Delivery Address: 789 Matina Crossing, Davao'),
      findsOneWidget,
    );

    final placedOrder = orderCtrl.lastConfirmedOrder!;
    await repository.updateOrder(
      placedOrder.copyWith(status: OrderStatus.outForDelivery),
    );
    await tester.pumpAndSettle();

    expect(find.text('Out for Delivery!'), findsOneWidget);
    expect(find.text('Out for Delivery'), findsOneWidget);
  });

  test('Notification coordinator notifies buyer on COD and vendor on new orders', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = InMemoryMarketRepository();
    final cacheService = LocalCacheService();
    final stalls = await repository.getStalls();
    final stall = stalls.first;
    final products = await repository.getProductsForStall(stall.id);

    final buyerDisplay = _RecordingNotificationDisplay();
    final buyerTokens = _FakePushTokenGateway();
    final buyerCoordinator = OrderNotificationCoordinator(
      repository: repository,
      cacheService: cacheService,
      display: buyerDisplay,
      pushTokenGateway: buyerTokens,
    );

    final codOrder = OrderModel(
      id: 'ORD-NOTIF-1',
      buyerId: 'buyer-notif-1',
      buyerName: 'Buyer Notif',
      buyerPhone: '09171230000',
      stallId: stall.id,
      stallName: stall.name,
      items: [OrderItemModel(product: products.first, quantity: 1)],
      pickupTimeLabel: '',
      paymentMethod: PaymentMethod.cashOnDelivery,
      deliveryAddress: '101 Claveria St',
      createdAt: DateTime(2026, 12, 14),
    );
    await repository.placeOrder(codOrder);

    await buyerCoordinator.startForBuyer('buyer-notif-1');
    await Future<void>.delayed(Duration.zero);
    expect(buyerTokens.syncedUserIds, ['buyer-notif-1']);
    expect(buyerDisplay.shown, isEmpty);

    await repository.updateOrder(
      codOrder.copyWith(status: OrderStatus.outForDelivery),
    );
    await Future<void>.delayed(Duration.zero);

    expect(buyerDisplay.shown, hasLength(1));
    expect(buyerDisplay.shown.first.title, 'Out for delivery!');
    expect(
      buyerDisplay.shown.first.body,
      contains('101 Claveria St'),
    );

    final vendorDisplay = _RecordingNotificationDisplay();
    final vendorCoordinator = OrderNotificationCoordinator(
      repository: repository,
      cacheService: cacheService,
      display: vendorDisplay,
    );
    await vendorCoordinator.startForVendor(
      userId: 'vendor-user-1',
      stallId: stall.id,
    );
    await Future<void>.delayed(Duration.zero);
    expect(vendorDisplay.shown, isEmpty);

    await repository.placeOrder(
      OrderModel(
        id: 'ORD-NOTIF-2',
        buyerId: 'buyer-notif-2',
        buyerName: 'Second Buyer',
        buyerPhone: '09179998888',
        stallId: stall.id,
        stallName: stall.name,
        items: [OrderItemModel(product: products.first, quantity: 2)],
        pickupTimeLabel: '',
        paymentMethod: PaymentMethod.cashOnDelivery,
        deliveryAddress: '202 Roxas Ave',
        createdAt: DateTime(2026, 12, 14),
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(vendorDisplay.shown, hasLength(1));
    expect(vendorDisplay.shown.first.title, 'New COD order from Second Buyer');
    expect(vendorDisplay.shown.first.body, contains('1 item •'));

    await buyerCoordinator.stop();
    await vendorCoordinator.stop();
  });

  testWidgets('sign out prompts for confirmation and resets buyer session', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = InMemoryMarketRepository();
    final stalls = await repository.getStalls();
    final products = await repository.getProductsForStall(stalls.first.id);
    final authGateway = _FakeAuthGateway()..hasUser = true;
    final orderController = OrderController(
      repository: repository,
      cacheService: LocalCacheService(),
    )..addToCart(stalls.first, products.first);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthGateway>.value(value: authGateway),
          ChangeNotifierProvider(
            create: (_) => StallBoardController(
              repository: repository,
              psgcApiService: _FakePsgcApiService(),
            ),
          ),
          ChangeNotifierProvider.value(value: orderController),
        ],
        child: MaterialApp(
          routes: {
            AppRoutes.login: (_) => const Scaffold(body: Text('Login Screen')),
            AppRoutes.profile: (_) => const ProfileView(),
          },
          home: const MarketBoardView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(authGateway.hasUser, isTrue);
    expect(orderController.totalItemCount, 1);

    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out').last);
    await tester.pumpAndSettle();

    expect(authGateway.hasUser, isFalse);
    expect(orderController.totalItemCount, 0);
    expect(find.text('Login Screen'), findsOneWidget);
  });

  test('OrderController generates distinct IDs for rapid back-to-back orders', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = InMemoryMarketRepository();
    final stall = (await repository.getStalls()).first;
    final product = (await repository.getProductsForStall(stall.id)).first;
    final controller = OrderController(
      repository: repository,
      cacheService: LocalCacheService(),
    );
    const buyer = UserModel(
      id: 'buyer-rapid',
      name: 'Rapid Buyer',
      phoneNumber: '09170000001',
      role: UserRole.buyer,
    );

    controller.addToCart(stall, product);
    final first = await controller.submitPreOrder(buyer);
    controller.addToCart(stall, product);
    final second = await controller.submitPreOrder(buyer);

    expect(first, isNotNull);
    expect(second, isNotNull);
    expect(first!.id, isNot(second!.id));
  });

  testWidgets('BuyerOrdersView lists buyer orders and opens live stub', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = InMemoryMarketRepository();
    final authGateway = _FakeAuthGateway()
      ..hasUser = true
      ..userId = 'buyer-sample';

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthGateway>.value(value: authGateway),
          ChangeNotifierProvider(
            create: (_) => OrderController(
              repository: repository,
              cacheService: LocalCacheService(),
            ),
          ),
        ],
        child: MaterialApp(
          onGenerateRoute: AppRoutes.onGenerateRoute,
          home: const BuyerOrdersView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Ate Maria's Fresh Gulay"), findsOneWidget);
    expect(find.textContaining('#1001'), findsOneWidget);

    await tester.tap(find.textContaining('#1001'));
    await tester.pumpAndSettle();
    expect(find.text('Pickup Confirmation Stub'), findsOneWidget);
  });

  testWidgets('VendorInventoryView supports editing and deleting products', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const stall = StallModel(
      id: 'stall-1',
      vendorId: 'vendor-1',
      name: "Ate Maria's Fresh Gulay",
      section: MarketSection.vegetables,
      marketName: 'Bankerohan Public Market',
      city: 'City of Davao',
      barangay: 'Poblacion District (Bankerohan)',
    );
    final repository = InMemoryMarketRepository();
    final authGateway = _FakeAuthGateway()..vendorStallId = stall.id;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthGateway>.value(value: authGateway),
          Provider<StallImageService>.value(
            value: _FakeStallImageService(stall),
          ),
          ChangeNotifierProvider(
            create: (_) => VendorController(
              repository: repository,
              cacheService: LocalCacheService(),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const VendorInventoryView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final editBtn = find.byTooltip('Edit Kangkong (Fresh Bundle)');
    await tester.scrollUntilVisible(
      editBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(editBtn);
    await tester.pumpAndSettle();
    await tester.tap(editBtn);
    await tester.pumpAndSettle();

    final saveBtn = find.text('Save Changes');
    await tester.scrollUntilVisible(
      saveBtn,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    expect(find.text('Edit Item: Kangkong (Fresh Bundle)'), findsOneWidget);
    expect(saveBtn, findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product Name (e.g. Talong)'),
      'Kangkong Organic',
    );
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    final deleteBtn = find.byTooltip('Delete Kangkong Organic');
    await tester.scrollUntilVisible(
      deleteBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(deleteBtn);
    await tester.pumpAndSettle();
    expect(find.text('Kangkong Organic'), findsOneWidget);
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();
    expect(find.text('Delete product?'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Kangkong Organic'), findsNothing);
  });

  test('StallBoardController falls back to cached PSGC locations offline', () async {
    SharedPreferences.setMockInitialValues({});
    final cacheService = LocalCacheService();
    final repository = InMemoryMarketRepository();
    final psgcService = _ToggleFailPsgcApiService();
    final controller = StallBoardController(
      repository: repository,
      psgcApiService: psgcService,
      cacheService: cacheService,
    );

    await controller.initializeBoard();
    expect(controller.cities.map((c) => c.name), ['City of Davao']);
    expect(controller.locationError, isNull);

    psgcService.shouldFail = true;
    final offlineController = StallBoardController(
      repository: repository,
      psgcApiService: psgcService,
      cacheService: cacheService,
    );
    await offlineController.initializeBoard();

    expect(offlineController.cities.map((c) => c.name), ['City of Davao']);
    expect(offlineController.locationError, isNull);
  });
}

Widget _marketBoardApp(_FakeAuthGateway authGateway) {
  final repository = InMemoryMarketRepository();
  return MultiProvider(
    providers: [
      Provider<AuthGateway>.value(value: authGateway),
      ChangeNotifierProvider(
        create: (_) => StallBoardController(
          repository: repository,
          psgcApiService: _FakePsgcApiService(),
        ),
      ),
      ChangeNotifierProvider(
        create: (_) => OrderController(
          repository: repository,
          cacheService: LocalCacheService(),
        ),
      ),
    ],
    child: MaterialApp(
      home: MarketBoardView(key: ValueKey(authGateway.destination.name)),
    ),
  );
}

class _FakePsgcApiService extends PsgcApiService {
  @override
  Future<List<MarketLocationModel>> fetchCities({
    String? regionCode,
    String? provinceCode,
  }) async => const [];
}

class _ToggleFailPsgcApiService extends PsgcApiService {
  bool shouldFail = false;

  @override
  Future<List<MarketLocationModel>> fetchCities({
    String? regionCode,
    String? provinceCode,
  }) async {
    if (shouldFail) throw StateError('Network offline');
    return const [MarketLocationModel(code: '1130700000', name: 'City of Davao')];
  }
}

class _FakeStallImageService extends StallImageService {
  _FakeStallImageService(this.stall);

  final StallModel stall;

  @override
  Future<StallModel> getOwnedStall(String stallId) async => stall;
}

class _FakeFirestoreAdminService extends FirestoreAdminService {
  @override
  Future<AdminOverviewSummary> getOverviewSummary() async =>
      const AdminOverviewSummary(
        pendingApplications: 0,
        activeVendors: 0,
        openStalls: 0,
        ordersToday: 0,
      );

  @override
  Future<List<VendorApplicationModel>> getApplications() async => [];

  @override
  Future<List<Map<String, dynamic>>> getUsers() async => [];

  @override
  Future<List<StallModel>> getStalls() async => [];

  @override
  Future<AdminReportSummary> getReportSummary() async =>
      const AdminReportSummary(
        orderCount: 0,
        completedOrders: 0,
        pendingOrders: 0,
        completedSales: 0,
      );

  @override
  Future<List<AdminAuditLogModel>> getAdminAuditLogs() async => [];
}

class _FakeAuthGateway implements AuthGateway {
  bool hasUser = false;
  String? userId = 'test-user-1';
  AuthDestination destination = AuthDestination.buyer;
  String? vendorStallId;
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
  Future<AuthDestination> getDestination() async => destination;

  @override
  Future<bool> hasSignedInUser() async => hasUser;

  @override
  String? get currentUserId => hasUser ? userId : null;

  @override
  Future<String?> getVendorStallId() async => vendorStallId;

  @override
  Future<void> signOut() async {
    hasUser = false;
  }
}

class _RecordedNotification {
  const _RecordedNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final String? payload;
}

class _RecordingNotificationDisplay implements NotificationDisplay {
  final List<_RecordedNotification> shown = [];

  @override
  Future<void> initialize() async {}

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    shown.add(
      _RecordedNotification(
        id: id,
        title: title,
        body: body,
        payload: payload,
      ),
    );
  }
}

class _FakePushTokenGateway implements PushTokenGateway {
  final List<String> syncedUserIds = [];

  @override
  Future<void> initialize({
    required void Function(String title, String body, String? payload)
    onForegroundMessage,
  }) async {}

  @override
  Future<void> syncTokenForUser(String uid) async {
    syncedUserIds.add(uid);
  }
}
