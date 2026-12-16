import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../core/routes/app_routes.dart';

/// Item configuration for [FloatingPillNavBar].
class FloatingPillNavItem {
  const FloatingPillNavItem({
    required this.icon,
    required this.label,
    this.selectedIcon,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final int badgeCount;
}

/// Floating pill-shaped bottom navigation bar shared across Buyer, Vendor, and Admin views.
class FloatingPillNavBar extends StatelessWidget {
  const FloatingPillNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<FloatingPillNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Material(
          elevation: 8,
          shadowColor: Colors.black.withValues(alpha: 0.16),
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
            side: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.75),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavPillButton(
                      item: items[i],
                      selected: i == currentIndex,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavPillButton extends StatelessWidget {
  const _NavPillButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final FloatingPillNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground = selected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurfaceVariant;

    return Tooltip(
      message: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? colorScheme.primaryContainer
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    selected ? (item.selectedIcon ?? item.icon) : item.icon,
                    size: 20,
                    color: foreground,
                  ),
                  if (item.badgeCount > 0)
                    Positioned(
                      right: -9,
                      top: -5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${item.badgeCount}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: foreground,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared buyer floating pill navigation bar across Market, Orders, Basket, and Profile.
class BuyerFloatingNavBar extends StatelessWidget {
  const BuyerFloatingNavBar({super.key, required this.currentIndex});

  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final basketCount = context.select<OrderController, int>(
      (ctrl) => ctrl.totalItemCount,
    );

    return FloatingPillNavBar(
      currentIndex: currentIndex,
      items: [
        const FloatingPillNavItem(
          icon: Icons.storefront_outlined,
          selectedIcon: Icons.storefront,
          label: 'Market',
        ),
        const FloatingPillNavItem(
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long,
          label: 'Orders',
        ),
        FloatingPillNavItem(
          icon: Icons.shopping_basket_outlined,
          selectedIcon: Icons.shopping_basket,
          label: 'Basket',
          badgeCount: basketCount,
        ),
        const FloatingPillNavItem(
          icon: Icons.person_outline,
          selectedIcon: Icons.person,
          label: 'Profile',
        ),
      ],
      onTap: (index) {
        if (index == currentIndex) return;
        final navigator = Navigator.of(context);
        switch (index) {
          case 0:
            navigator.pushNamedAndRemoveUntil(
              AppRoutes.marketBoard,
              (_) => false,
            );
          case 1:
            if (currentIndex == 0) {
              navigator.pushNamed(AppRoutes.buyerOrders);
            } else {
              navigator.pushReplacementNamed(AppRoutes.buyerOrders);
            }
          case 2:
            if (currentIndex == 0) {
              navigator.pushNamed(AppRoutes.cartCheckout);
            } else {
              navigator.pushReplacementNamed(AppRoutes.cartCheckout);
            }
          case 3:
            if (currentIndex == 0) {
              navigator.pushNamed(AppRoutes.profile);
            } else {
              navigator.pushReplacementNamed(AppRoutes.profile);
            }
        }
      },
    );
  }
}

/// Shared vendor floating pill navigation bar across Dashboard, Inventory, Checklist, and Profile.
class VendorFloatingNavBar extends StatelessWidget {
  const VendorFloatingNavBar({super.key, required this.currentIndex});

  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return FloatingPillNavBar(
      currentIndex: currentIndex,
      items: const [
        FloatingPillNavItem(
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard,
          label: 'Home',
        ),
        FloatingPillNavItem(
          icon: Icons.inventory_2_outlined,
          selectedIcon: Icons.inventory_2,
          label: 'Inventory',
        ),
        FloatingPillNavItem(
          icon: Icons.checklist_outlined,
          selectedIcon: Icons.checklist,
          label: 'Checklist',
        ),
        FloatingPillNavItem(
          icon: Icons.person_outline,
          selectedIcon: Icons.person,
          label: 'Profile',
        ),
      ],
      onTap: (index) {
        if (index == currentIndex) return;
        final navigator = Navigator.of(context);
        switch (index) {
          case 0:
            navigator.pushNamedAndRemoveUntil(
              AppRoutes.vendorDashboard,
              (_) => false,
            );
          case 1:
            navigator.pushReplacementNamed(AppRoutes.vendorInventory);
          case 2:
            navigator.pushReplacementNamed(AppRoutes.vendorChecklist);
          case 3:
            navigator.pushReplacementNamed(AppRoutes.profile);
        }
      },
    );
  }
}
