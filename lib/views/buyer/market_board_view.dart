import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../controllers/stall_board_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/market_location_model.dart';
import '../../services/firebase_auth_service.dart';
import '../../services/notification_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/category_chip_bar.dart';
import '../widgets/stall_card.dart';

/// Core Feature 1: Daily Stall and Price Board.
/// Displays participating wet market stalls categorized by section and PSGC location.
class MarketBoardView extends StatefulWidget {
  const MarketBoardView({super.key});

  @override
  State<MarketBoardView> createState() => _MarketBoardViewState();
}

class _MarketBoardViewState extends State<MarketBoardView> {
  late final Future<AuthDestination> _authDestination;

  @override
  void initState() {
    super.initState();
    final authGateway = context.read<AuthGateway>();
    _authDestination = authGateway.getDestination();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StallBoardController>().initializeBoard();
      context.read<OrderController>().loadLastPickupStub();
      final userId = authGateway.currentUserId;
      if (userId != null && userId.isNotEmpty) {
        OrderNotificationCoordinator.maybeOf(context)?.startForBuyer(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final board = context.watch<StallBoardController>();
    final orderCtrl = context.watch<OrderController>();
    final stalls = board.filteredStalls;

    return Scaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'PalengkeGo Stall Board'),
        actions: [
          if (orderCtrl.lastConfirmedOrder != null)
            IconButton(
              tooltip: orderCtrl.lastConfirmedOrder!.isCashOnDelivery
                  ? 'Latest Delivery Stub'
                  : 'Latest Pickup Stub',
              icon: const Icon(Icons.receipt_long),
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  AppRoutes.orderConfirmation,
                  arguments: orderCtrl.lastConfirmedOrder,
                );
              },
            ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Pre-Order Basket',
                icon: const Icon(Icons.shopping_basket_outlined),
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.cartCheckout),
              ),
              if (orderCtrl.totalItemCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: CircleAvatar(
                    radius: 9,
                    backgroundColor:
                        Theme.of(context).colorScheme.secondaryContainer,
                    child: Text(
                      '${orderCtrl.totalItemCount}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          FutureBuilder<AuthDestination>(
            future: _authDestination,
            builder: (context, snapshot) {
              if (snapshot.data != AuthDestination.buyer) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: 'Apply as a Vendor',
                icon: const Icon(Icons.storefront_outlined),
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.vendorApplication),
              );
            },
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                await OrderNotificationCoordinator.maybeOf(context)?.stop();
                if (!context.mounted) return;
                await context.read<AuthGateway>().signOut();
                if (context.mounted) {
                  Navigator.pushReplacementNamed(context, AppRoutes.login);
                }
              } on FirebaseAuthException catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(firebaseAuthErrorMessage(error))),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Find your market',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  'Browse stalls and morning prices by location.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search stall, wet market, or section...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: board.updateSearchQuery,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<MarketLocationModel?>(
                    initialValue: board.selectedCity,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'PSGC City / Municipality',
                    ),
                    items: [
                      const DropdownMenuItem<MarketLocationModel?>(
                        value: null,
                        child: Text('All Cities'),
                      ),
                      ...board.cities.map(
                        (city) => DropdownMenuItem<MarketLocationModel?>(
                          value: city,
                          child: Text(
                            city.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: board.isLoadingLocations
                        ? null
                        : board.selectCity,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<MarketLocationModel?>(
                    initialValue: board.selectedBarangay,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Barangay'),
                    items: [
                      const DropdownMenuItem<MarketLocationModel?>(
                        value: null,
                        child: Text('All Barangays'),
                      ),
                      ...board.barangays.map(
                        (b) => DropdownMenuItem<MarketLocationModel?>(
                          value: b,
                          child: Text(b.name, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: board.isLoadingLocations
                        ? null
                        : board.selectBarangay,
                  ),
                ),
              ],
            ),
          ),
          if (board.isLoadingLocations) const LinearProgressIndicator(),
          if (board.locationError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      board.locationError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: board.isLoadingLocations
                        ? null
                        : board.retryLocationLoad,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          CategoryChipBar(
            selectedSection: board.selectedSection,
            onSelected: board.selectSection,
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Market stalls',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          Expanded(
            child: board.isLoading
                ? const Center(child: CircularProgressIndicator())
                : stalls.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 36,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 10),
                        const Text('No matching market stalls found.'),
                      ],
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth >= 720
                          ? 3
                          : 2;
                      final tileWidth =
                          (constraints.maxWidth -
                              24 -
                              (crossAxisCount - 1) * 10) /
                          crossAxisCount;
                      final tileExtent = tileWidth < 220
                          ? 270.0
                          : tileWidth < 300
                          ? 260.0
                          : 220.0;

                      return GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: tileExtent,
                        ),
                        itemCount: stalls.length,
                        itemBuilder: (context, index) {
                          final stall = stalls[index];
                          return StallCard(
                            stall: stall,
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.stallDetail,
                              arguments: stall,
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
