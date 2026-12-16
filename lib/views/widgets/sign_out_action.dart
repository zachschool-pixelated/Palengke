import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/order_controller.dart';
import '../../controllers/vendor_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../services/firebase_auth_service.dart';
import '../../services/notification_service.dart';

/// Prompts for confirmation, clears local session state, signs out, and
/// returns to the login route.
Future<void> confirmAndSignOut(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text(
        'Are you sure you want to sign out of your PalengkeGo account?',
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Sign Out'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  if (!context.mounted || confirmed != true) return;

  try {
    await OrderNotificationCoordinator.maybeOf(context)?.stop();
    if (!context.mounted) return;
    await _maybeRead<OrderController>(context)?.resetSession();
    if (!context.mounted) return;
    await _maybeRead<VendorController>(context)?.resetSession();
    if (!context.mounted) return;
    await context.read<AuthGateway>().signOut();
    if (context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (_) => false,
      );
    }
  } on FirebaseAuthException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(firebaseAuthErrorMessage(error))),
      );
    }
  }
}

T? _maybeRead<T>(BuildContext context) {
  try {
    return context.read<T>();
  } on ProviderNotFoundException {
    return null;
  }
}
