import 'package:material_ui/material_ui.dart';

import '../../models/stall_model.dart';

class MarketSectionBadge extends StatelessWidget {
  const MarketSectionBadge({super.key, required this.section});

  final MarketSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground = switch (section) {
      MarketSection.vegetables => colorScheme.primary,
      MarketSection.meat => colorScheme.error,
      MarketSection.seafood => colorScheme.tertiary,
      MarketSection.fruits => colorScheme.secondary,
    };
    final icon = switch (section) {
      MarketSection.vegetables => Icons.eco_outlined,
      MarketSection.meat => Icons.set_meal_outlined,
      MarketSection.seafood => Icons.water_drop_outlined,
      MarketSection.fruits => Icons.local_florist_outlined,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: foreground.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.22 : 0.1,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Text(
            section.label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
