import 'package:material_ui/material_ui.dart';

import '../../models/order_model.dart';
import '../../models/stall_model.dart';
import '../../services/firebase_auth_service.dart';
import '../../views/auth/phone_login_view.dart';
import '../../views/auth/register_account_view.dart';
import '../../views/admin/admin_dashboard_view.dart';
import '../../views/buyer/buyer_orders_view.dart';
import '../../views/buyer/cart_checkout_view.dart';
import '../../views/buyer/market_board_view.dart';
import '../../views/buyer/order_confirmation_view.dart';
import '../../views/buyer/stall_detail_view.dart';
import '../../views/profile/profile_view.dart';
import '../../views/startup_loading_view.dart';
import '../../views/vendor/vendor_application_view.dart';
import '../../views/vendor/vendor_dashboard_view.dart';
import '../../views/vendor/vendor_inventory_view.dart';
import '../../views/vendor/vendor_packing_checklist_view.dart';

/// Central named route registry for Navigator transitions.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String marketBoard = '/market-board';
  static const String stallDetail = '/stall-detail';
  static const String cartCheckout = '/cart-checkout';
  static const String orderConfirmation = '/order-confirmation';
  static const String buyerOrders = '/buyer-orders';
  static const String vendorDashboard = '/vendor-dashboard';
  static const String vendorInventory = '/vendor-inventory';
  static const String vendorChecklist = '/vendor-checklist';
  static const String vendorApplication = '/vendor-application';
  static const String adminDashboard = '/admin';
  static const String profile = '/profile';

  static String homeFor(AuthDestination destination) {
    switch (destination) {
      case AuthDestination.buyer:
        return marketBoard;
      case AuthDestination.vendor:
        return vendorDashboard;
      case AuthDestination.admin:
        return adminDashboard;
    }
  }

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const StartupLoadingView());
      case login:
        return MaterialPageRoute(builder: (_) => const PhoneLoginView());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterAccountView());
      case vendorApplication:
        return MaterialPageRoute(
          builder: (_) => const VendorApplicationView(),
        );
      case adminDashboard:
        return MaterialPageRoute(builder: (_) => const AdminDashboardView());
      case marketBoard:
        return MaterialPageRoute(builder: (_) => const MarketBoardView());
      case stallDetail:
        final stall = settings.arguments as StallModel;
        return MaterialPageRoute(builder: (_) => StallDetailView(stall: stall));
      case cartCheckout:
        return MaterialPageRoute(builder: (_) => const CartCheckoutView());
      case orderConfirmation:
        final order = settings.arguments as OrderModel;
        return MaterialPageRoute(
          builder: (_) => OrderConfirmationView(order: order),
        );
      case buyerOrders:
        return MaterialPageRoute(builder: (_) => const BuyerOrdersView());
      case vendorDashboard:
        return MaterialPageRoute(builder: (_) => const VendorDashboardView());
      case vendorInventory:
        return MaterialPageRoute(builder: (_) => const VendorInventoryView());
      case vendorChecklist:
        return MaterialPageRoute(
          builder: (_) => const VendorPackingChecklistView(),
        );
      case profile:
        return MaterialPageRoute(builder: (_) => const ProfileView());
      default:
        return MaterialPageRoute(builder: (_) => const PhoneLoginView());
    }
  }
}
