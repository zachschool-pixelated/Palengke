import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/routes/app_routes.dart';
import '../services/firebase_auth_service.dart';
import 'widgets/app_logo.dart';

class StartupLoadingView extends StatefulWidget {
  const StartupLoadingView({super.key});

  @override
  State<StartupLoadingView> createState() => _StartupLoadingViewState();
}

class _StartupLoadingViewState extends State<StartupLoadingView> {
  late final Timer _startupTimer;
  bool _isRestoringSession = true;
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    _startupTimer = Timer(const Duration(seconds: 2), () {
      _restoreSession();
    });
  }

  Future<void> _restoreSession() async {
    try {
      final auth = context.read<AuthGateway>();
      if (!await auth.hasSignedInUser()) {
        _openRoute(AppRoutes.login);
        return;
      }
      final destination = await auth.getDestination();
      _openRoute(AppRoutes.homeFor(destination));
    } on FirebaseException catch (error) {
      if (mounted) {
        setState(() {
          _isRestoringSession = false;
          _restoreError =
              error.message ?? 'Could not verify the saved account session.';
        });
      }
    } on StateError catch (error) {
      if (mounted) {
        setState(() {
          _isRestoringSession = false;
          _restoreError = error.message;
        });
      }
    }
  }

  void _openRoute(String route) {
    if (mounted) Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  void dispose() {
    _startupTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(size: 160),
              const SizedBox(height: 20),
              Text(
                AppConstants.appName,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppConstants.appTagline,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              if (_isRestoringSession) ...[
                SizedBox.square(
                  dimension: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Loading...',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ] else ...[
                Text(
                  _restoreError ?? 'Could not restore your account session.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _isRestoringSession = true;
                      _restoreError = null;
                    });
                    _restoreSession();
                  },
                  child: const Text('Try again'),
                ),
                TextButton(
                  onPressed: () => _openRoute(AppRoutes.login),
                  child: const Text('Continue to login'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
