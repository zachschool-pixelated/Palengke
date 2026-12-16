import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:palengkego/core/theme/app_theme.dart';
import 'package:palengkego/models/stall_model.dart';
import 'package:palengkego/views/admin/admin_stalls_view.dart';

void main() {
  testWidgets('AdminStallsView formats stall details and status cleanly', (
    tester,
  ) async {
    final stalls = [
      const StallModel(
        id: 'stall-1',
        vendorId: 'vendor-1',
        name: 'Santos Fresh Catch',
        section: MarketSection.seafood,
        marketName: 'Pasig Mega Market',
        barangay: 'San Nicolas',
        city: 'Pasig City',
        province: 'Metro Manila',
        isPriorityFeatured: true,
        isOpen: true,
      ),
      const StallModel(
        id: 'stall-2',
        vendorId: 'vendor-2',
        name: 'Reyes Greens',
        section: MarketSection.vegetables,
        marketName: 'Pasig Mega Market',
        barangay: 'Pineda',
        city: 'Pasig City',
        isOpen: false,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AdminStallsView(
            stalls: Future.value(stalls),
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Santos Fresh Catch'), findsOneWidget);
    expect(find.text('Featured'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Accepting orders'), findsOneWidget);
    expect(find.text('Closed for orders'), findsOneWidget);
    expect(find.text('San Nicolas, Pasig City, Metro Manila'), findsOneWidget);
    expect(find.byType(Switch), findsNWidgets(2));
  });
}
