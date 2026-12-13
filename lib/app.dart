import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/order_controller.dart';
import 'controllers/stall_board_controller.dart';
import 'controllers/vendor_controller.dart';
import 'core/constants/app_constants.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/firestore_admin_service.dart';
import 'services/firestore_market_repository.dart';
import 'services/local_cache_service.dart';
import 'services/market_repository.dart';
import 'services/psgc_api_service.dart';
import 'services/stall_image_service.dart';

/// Root application widget wiring MVC Services, Controllers, and Routes.
class PalengkeGoApp extends StatelessWidget {
  const PalengkeGoApp({
    super.key,
    this.authGateway,
    this.marketRepository,
  });

  final AuthGateway? authGateway;
  final MarketRepository? marketRepository;

  @override
  Widget build(BuildContext context) {
    final AuthService authService = MockPhoneAuthService();
    final AuthGateway firebaseAuthGateway =
        authGateway ?? FirebaseAuthService();
    final MarketRepository repository =
        marketRepository ?? FirestoreMarketRepository();
    final PsgcApiService psgcApiService = PsgcApiService();
    final LocalCacheService localCacheService = LocalCacheService();

    return MultiProvider(
      providers: [
        Provider<AuthGateway>.value(value: firebaseAuthGateway),
        Provider<FirestoreAdminService>(
          create: (_) => FirestoreAdminService(),
        ),
        Provider<StallImageService>(
          create: (_) => StallImageService(),
        ),
        Provider<PsgcApiService>.value(value: psgcApiService),
        ChangeNotifierProvider(
          create: (_) => AuthController(authService: authService),
        ),
        ChangeNotifierProvider(
          create: (_) => StallBoardController(
            repository: repository,
            psgcApiService: psgcApiService,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => OrderController(
            repository: repository,
            cacheService: localCacheService,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => VendorController(
            repository: repository,
            cacheService: localCacheService,
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
