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
import '../widgets/floating_pill_nav_bar.dart';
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
  final _searchCtrl = TextEditingController();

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
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final board = context.watch<StallBoardController>();
    final stalls = board.filteredStalls;

    return Scaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'PalengkeGo Stall Board'),
        actions: [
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
        ],
      ),
      bottomNavigationBar: const BuyerFloatingNavBar(currentIndex: 0),
      body: RefreshIndicator(
        onRefresh: board.refreshBoard,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 720 ? 3 : 2;
            final tileWidth =
                (constraints.maxWidth - 24 - (crossAxisCount - 1) * 10) /
                crossAxisCount;
            final textScale = MediaQuery.textScalerOf(
              context,
            ).scale(1.0).clamp(1.0, 1.4);
            final tileExtent = (tileWidth < 220 ? 250.0 : 252.0) * textScale;
            final openCount = stalls.where((s) => s.isOpen).length;

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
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
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: TextField(
                          controller: _searchCtrl,
                          decoration: InputDecoration(
                            hintText: 'Search stall, wet market, or section...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: board.searchQuery.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear search',
                                    icon: const Icon(Icons.close),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      board.updateSearchQuery('');
                                    },
                                  )
                                : null,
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
                                  labelText: 'City / Municipality',
                                ),
                                items: [
                                  const DropdownMenuItem<MarketLocationModel?>(
                                    value: null,
                                    child: Text('All Cities'),
                                  ),
                                  ...board.cities.map(
                                    (city) =>
                                        DropdownMenuItem<MarketLocationModel?>(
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
                                decoration: const InputDecoration(
                                  labelText: 'Barangay',
                                ),
                                disabledHint: const Text('Select city first'),
                                items: [
                                  const DropdownMenuItem<MarketLocationModel?>(
                                    value: null,
                                    child: Text('All Barangays'),
                                  ),
                                  ...board.barangays.map(
                                    (b) =>
                                        DropdownMenuItem<MarketLocationModel?>(
                                          value: b,
                                          child: Text(
                                            b.name,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                  ),
                                ],
                                onChanged:
                                    board.selectedCity == null ||
                                        board.isLoadingLocations
                                    ? null
                                    : board.selectBarangay,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (board.isLoadingLocations)
                        const LinearProgressIndicator(),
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
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: Row(
                          children: [
                            Text(
                              'Market stalls',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 8),
                            if (!board.isLoading)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$openCount open',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onPrimaryContainer,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (board.isLoading)
                  SliverPadding(
                    padding: const EdgeInsets.all(12),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: tileExtent,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => const _StallSkeletonCard(),
                        childCount: 4,
                      ),
                    ),
                  )
                else if (stalls.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.storefront_outlined,
                              size: 40,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 10),
                            const Text('No matching market stalls found.'),
                            if (board.hasActiveFilters) ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  board.clearFilters();
                                },
                                icon: const Icon(Icons.filter_alt_off_outlined),
                                label: const Text('Clear filters'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(12),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: tileExtent,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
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
                        childCount: stalls.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StallSkeletonCard extends StatelessWidget {
  const _StallSkeletonCard();

  @override
  Widget build(BuildContext context) {
    final tint = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 72,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              height: 14,
              width: 110,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 12,
              width: 75,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const Spacer(),
            Container(
              height: 12,
              width: 90,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
