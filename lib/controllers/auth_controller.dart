import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';

/// MVC Controller handling mobile phone / OTP authentication state.
class AuthController extends ChangeNotifier {
  AuthController({required this._authService});

  final AuthService _authService;

  UserModel? _currentUser;
  bool _otpSent = false;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  bool get otpSent => _otpSent;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;

  Future<void> requestOtp(String phoneNumber) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      if (phoneNumber.trim().length < 10) {
        throw ArgumentError('Please enter a valid 10 or 11-digit mobile number.');
      }
      await _authService.sendOtp(phoneNumber);
      _otpSent = true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Invalid argument(s): ', '');
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> verifyAndSignIn({
    required String phoneNumber,
    required String otpCode,
    required UserRole role,
    required String displayName,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      _currentUser = await _authService.verifyOtp(
        phoneNumber: phoneNumber,
        otpCode: otpCode,
        role: role,
        displayName: displayName,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Invalid argument(s): ', '');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    _otpSent = false;
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
