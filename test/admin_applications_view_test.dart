import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:palengkego/core/theme/app_theme.dart';
import 'package:palengkego/models/stall_model.dart';
import 'package:palengkego/models/vendor_application_model.dart';
import 'package:palengkego/views/admin/admin_applications_view.dart';

void main() {
  testWidgets('AdminApplicationsView formats application details cleanly', (
    tester,
  ) async {
    final applications = [
      VendorApplicationModel(
        id: 'app-1',
        applicantId: 'user-1',
        applicantName: 'Maria Santos',
        email: 'maria@example.com',
        phoneNumber: '09171234567',
        stallName: 'Santos Fresh Catch',
        section: MarketSection.seafood,
        marketName: 'Pasig Mega Market',
        barangay: 'San Nicolas',
        city: 'Pasig City',
        province: 'Metro Manila',
        businessDescription: 'Daily bangus, tilapia, and shrimp.',
        status: VendorApplicationStatus.pending,
        submittedAt: DateTime(2026, 12, 14),
      ),
      VendorApplicationModel(
        id: 'app-2',
        applicantId: 'user-2',
        applicantName: 'Jose Reyes',
        email: 'jose@example.com',
        phoneNumber: '09181234567',
        stallName: 'Reyes Greens',
        section: MarketSection.vegetables,
        marketName: 'Pasig Mega Market',
        barangay: 'Pineda',
        city: 'Pasig City',
        businessDescription: 'Fresh highland vegetables.',
        status: VendorApplicationStatus.rejected,
        submittedAt: DateTime(2026, 12, 10),
        reviewNote: 'Missing market stall permit.',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AdminApplicationsView(
            applications: Future.value(applications),
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Santos Fresh Catch'), findsOneWidget);
    expect(find.text('Seafood • Submitted Dec 14, 2026'), findsOneWidget);
    expect(find.text('Maria Santos'), findsOneWidget);
    expect(find.text('Business description'), findsNWidgets(2));
    expect(find.text('Review note'), findsOneWidget);
    expect(find.text('Missing market stall permit.'), findsOneWidget);
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);
  });
}
