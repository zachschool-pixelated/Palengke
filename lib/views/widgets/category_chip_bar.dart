import 'package:material_ui/material_ui.dart';

import '../../models/stall_model.dart';

/// Horizontal filter bar for wet market sections (Vegetables, Meat, Seafood, Fruits).
class CategoryChipBar extends StatelessWidget {
  const CategoryChipBar({
    super.key,
    required this.selectedSection,
    required this.onSelected,
  });

  final MarketSection? selectedSection;
  final ValueChanged<MarketSection?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All'),
              selected: selectedSection == null,
              onSelected: (_) => onSelected(null),
            ),
          ),
          ...MarketSection.values.map((section) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(section.label),
                selected: selectedSection == section,
                onSelected: (_) => onSelected(section),
              ),
            );
          }),
        ],
      ),
    );
  }
}
