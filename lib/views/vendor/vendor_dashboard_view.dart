import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/vendor_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import '../../models/stall_model.dart';
import '../../services/firebase_auth_service.dart';
import '../../services/notification_service.dart';
import '../../services/stall_image_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/dashboard_charts.dart';
import '../widgets/floating_pill_nav_bar.dart';

/// Vendor Home / Analytics Dashboard computed from live stall inventory and orders.
class VendorDashboardView extends StatefulWidget {
  const VendorDashboardView({super.key});

  @override
  State<VendorDashboardView> createState() => _VendorDashboardViewState();
}

class _VendorDashboardViewState extends State<VendorDashboardView> {
  String? _stallId;
  StallModel? _stall;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadWorkspace());
  }

  Future<void> _loadWorkspace() async {
    try {
      final authGateway = context.read<AuthGateway>();
      final vendorController = context.read<VendorController>();
      StallImageService? stallImageService;
      try {
        stallImageService = context.read<StallImageService>();
      } catch (_) {
        stallImageService = null;
      }
      final stallId = await authGateway.getVendorStallId();
      if (stallId == null || stallId.isEmpty) {
        if (mounted) {
          setState(
            () => _loadError =
                'This account does not have an approved vendor stall.',
          );
        }
        return;
      }
      await vendorController.loadVendorWorkspace(stallId);
      StallModel? stall;
      try {
        stall = await stallImageService?.getOwnedStall(stallId);
      } catch (_) {
        stall = null;
      }
      if (!mounted) return;
      final userId = authGateway.currentUserId;
      if (userId != null && userId.isNotEmpty) {
        await OrderNotificationCoordinator.maybeOf(context)?.startForVendor(
          userId: userId,
          stallId: stallId,
        );
      }
      if (mounted) {
        setState(() {
          _stallId = stallId;
          _stall = stall;
          _loadError = vendorController.loadError;
        });
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        setState(
          () => _loadError =
              error.message ?? 'Could not load vendor dashboard.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendor = context.watch<VendorController>();
    final theme = Theme.of(context);
    final summary = VendorAnalyticsSummary.fromWorkspace(
      inventory: vendor.inventory,
      orders: vendor.incomingOrders,
    );

    return Scaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'Vendor Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh Dashboard',
            icon: const Icon(Icons.refresh),
            onPressed: _stallId == null
                ? null
                : () => vendor.loadVendorWorkspace(_stallId!),
          ),
        ],
      ),
      bottomNavigationBar: const VendorFloatingNavBar(currentIndex: 0),
      body: _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(_loadError!, textAlign: TextAlign.center),
              ),
            )
          : vendor.isLoading && _stallId == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                if (_stallId != null) {
                  await vendor.loadVendorWorkspace(_stallId!);
                }
              },
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  if (_stall != null) ...[
                    Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.storefront,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(
                          _stall!.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(_stall!.marketName),
                        trailing: Chip(
                          label: Text(_stall!.isOpen ? 'Open' : 'Closed'),
                          backgroundColor: _stall!.isOpen
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.errorContainer,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _stall!.isOpen
                                ? theme.colorScheme.onPrimaryContainer
                                : theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  GridView(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: 112,
                        ),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                    _MetricTile(
                      label: "Today's Sales",
                      value: '₱${summary.todaySales.toStringAsFixed(0)}',
                      icon: Icons.today_outlined,
                    ),
                    _MetricTile(
                      label: 'Completed Sales',
                      value: '₱${summary.completedSales.toStringAsFixed(0)}',
                      icon: Icons.payments_outlined,
                    ),
                    _MetricTile(
                      label: 'Orders to Pack',
                      value: '${summary.ordersToPack}',
                      icon: Icons.checklist_outlined,
                      onTap: () => Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.vendorChecklist,
                      ),
                    ),
                    _MetricTile(
                      label: 'Low / Out of Stock',
                      value: '${summary.lowStockProducts.length}',
                      icon: Icons.warning_amber_outlined,
                      highlightError: summary.lowStockProducts.isNotEmpty,
                      onTap: () => Navigator.pushNamedAndRemoveUntil(
                        context,
                        AppRoutes.vendorInventory,
                        (_) => false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Order Pipeline',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                PipelineBarChartCard(
                  stages: [
                    (
                      label: 'Pending',
                      count: summary.pendingCount,
                      color: const Color(0xFFD49A1A),
                    ),
                    (
                      label: 'Packing',
                      count: summary.packingCount,
                      color: const Color(0xFF2E7186),
                    ),
                    (
                      label: 'Ready',
                      count: summary.readyCount,
                      color: theme.colorScheme.primary,
                    ),
                    (
                      label: 'Done',
                      count: summary.completedCount,
                      color: const Color(0xFF4CAF50),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Top Selling Items',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (summary.topItems.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('No orders recorded yet.'),
                    ),
                  )
                else
                  Card(
                    child: Column(
                      children: [
                        for (final item in summary.topItems)
                          ListTile(
                            dense: true,
                            title: Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text('${item.unitsSold} sold'),
                            trailing: Text(
                              '₱${item.revenue.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  'Payment Breakdown',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                PaymentMixChartCard(paymentCounts: summary.paymentCounts),
                if (summary.lowStockProducts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Restock Alerts',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        for (final product in summary.lowStockProducts)
                          ListTile(
                            dense: true,
                            leading: Icon(
                              Icons.inventory_2_outlined,
                              color: product.stockCount <= 0
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.secondary,
                            ),
                            title: Text(product.name),
                            trailing: Text(
                              product.stockCount <= 0
                                  ? 'Sold out'
                                  : '${product.stockCount} ${product.unitLabel} left',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: product.stockCount <= 0
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlightError = false,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool highlightError;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = highlightError ? colors.error : colors.primary;
    final badgeBg = highlightError
        ? colors.errorContainer
        : colors.primaryContainer;
    final badgeFg = highlightError
        ? colors.onErrorContainer
        : colors.onPrimaryContainer;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: badgeFg),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TopSellingItem {
  const TopSellingItem({
    required this.name,
    required this.unitsSold,
    required this.revenue,
  });

  final String name;
  final int unitsSold;
  final double revenue;
}

class VendorAnalyticsSummary {
  const VendorAnalyticsSummary({
    required this.todaySales,
    required this.completedSales,
    required this.ordersToPack,
    required this.pendingCount,
    required this.packingCount,
    required this.readyCount,
    required this.completedCount,
    required this.lowStockProducts,
    required this.topItems,
    required this.paymentCounts,
  });

  final double todaySales;
  final double completedSales;
  final int ordersToPack;
  final int pendingCount;
  final int packingCount;
  final int readyCount;
  final int completedCount;
  final List<ProductModel> lowStockProducts;
  final List<TopSellingItem> topItems;
  final Map<PaymentMethod, int> paymentCounts;

  factory VendorAnalyticsSummary.fromWorkspace({
    required List<ProductModel> inventory,
    required List<OrderModel> orders,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    var todaySales = 0.0;
    var completedSales = 0.0;
    var pendingCount = 0;
    var packingCount = 0;
    var readyCount = 0;
    var completedCount = 0;
    final paymentCounts = <PaymentMethod, int>{};
    final itemBuckets = <String, ({String name, int units, double revenue})>{};

    for (final order in orders) {
      final isToday =
          order.createdAt.year == today.year &&
          order.createdAt.month == today.month &&
          order.createdAt.day == today.day;
      if (isToday) {
        todaySales += order.totalAmount;
      }
      switch (order.status) {
        case OrderStatus.pending:
          pendingCount++;
        case OrderStatus.packing:
          packingCount++;
        case OrderStatus.readyForPickup:
        case OrderStatus.outForDelivery:
          readyCount++;
        case OrderStatus.completed:
          completedCount++;
          completedSales += order.totalAmount;
      }
      paymentCounts[order.paymentMethod] =
          (paymentCounts[order.paymentMethod] ?? 0) + 1;

      for (final line in order.items) {
        final prev = itemBuckets[line.product.id];
        itemBuckets[line.product.id] = (
          name: line.product.name,
          units: (prev?.units ?? 0) + line.quantity,
          revenue: (prev?.revenue ?? 0.0) + line.lineTotal,
        );
      }
    }

    final topItems =
        itemBuckets.values
            .map(
              (b) => TopSellingItem(
                name: b.name,
                unitsSold: b.units,
                revenue: b.revenue,
              ),
            )
            .toList()
          ..sort((a, b) => b.unitsSold.compareTo(a.unitsSold));

    final lowStock =
        inventory.where((product) => product.stockCount <= 5).toList()
          ..sort((a, b) => a.stockCount.compareTo(b.stockCount));

    return VendorAnalyticsSummary(
      todaySales: todaySales,
      completedSales: completedSales,
      ordersToPack: pendingCount + packingCount,
      pendingCount: pendingCount,
      packingCount: packingCount,
      readyCount: readyCount,
      completedCount: completedCount,
      lowStockProducts: lowStock,
      topItems: topItems.take(5).toList(),
      paymentCounts: paymentCounts,
    );
  }
}
