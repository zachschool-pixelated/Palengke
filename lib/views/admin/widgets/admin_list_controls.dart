import 'package:material_ui/material_ui.dart';

class AdminListControls extends StatelessWidget {
  const AdminListControls({
    required this.searchLabel,
    required this.query,
    required this.onQueryChanged,
    this.filterLabel,
    this.filterValue,
    this.filterOptions,
    this.onFilterChanged,
    super.key,
  });

  final String searchLabel;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final String? filterLabel;
  final String? filterValue;
  final Map<String, String>? filterOptions;
  final ValueChanged<String?>? onFilterChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: searchLabel,
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: onQueryChanged,
          ),
          if (filterOptions != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: DropdownButtonFormField<String>(
                initialValue: filterValue,
                decoration: InputDecoration(labelText: filterLabel),
                items: filterOptions!.entries
                    .map(
                      (entry) => DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onFilterChanged,
              ),
            ),
        ],
      ),
    );
  }
}
