import 'package:material_ui/material_ui.dart';

import '../../../models/vendor_application_model.dart';

class ApplicationStatusChip extends StatelessWidget {
  const ApplicationStatusChip({super.key, required this.status});

  final VendorApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, bg, fg, border) = switch (status) {
      VendorApplicationStatus.pending => (
        'Pending',
        const Color(0xFFFFF8E1),
        const Color(0xFF8A6100),
        const Color(0xFFF5C84C),
      ),
      VendorApplicationStatus.approved => (
        'Approved',
        theme.colorScheme.primaryContainer,
        theme.colorScheme.onPrimaryContainer,
        theme.colorScheme.primary.withValues(alpha: 0.3),
      ),
      VendorApplicationStatus.rejected => (
        'Rejected',
        theme.colorScheme.errorContainer,
        theme.colorScheme.onErrorContainer,
        theme.colorScheme.error.withValues(alpha: 0.3),
      ),
    };

    return Chip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      backgroundColor: bg,
      side: BorderSide(color: border),
      labelStyle: TextStyle(
        color: fg,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
    );
  }
}
