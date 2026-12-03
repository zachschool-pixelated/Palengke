import 'package:material_ui/material_ui.dart';

import '../../models/stall_model.dart';

/// Card displaying a wet market stall in the Daily Stall & Price Board.
class StallCard extends StatelessWidget {
  const StallCard({
    super.key,
    required this.stall,
    required this.onTap,
  });

  final StallModel stall;
  final VoidCallback onTap;

  IconData _sectionIcon(MarketSection section) {
    switch (section) {
      case MarketSection.vegetables:
        return Icons.eco_outlined;
      case MarketSection.meat:
        return Icons.set_meal_outlined;
      case MarketSection.seafood:
        return Icons.phishing_outlined;
      case MarketSection.fruits:
        return Icons.local_florist_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      _sectionIcon(stall.section),
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const Spacer(),
                  if (stall.isPriorityFeatured)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Featured',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                stall.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                stall.section.label,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                stall.marketName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              Text(
                '${stall.barangay}, ${stall.city}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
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
