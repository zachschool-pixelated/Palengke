import '../models/user_model.dart';

/// Authentication service abstraction.
/// Swap [MockPhoneAuthService] with a FirebaseAuth implementation once
/// Firebase (`firebase_auth` + `flutterfire configure`) is attached.
abstract class AuthService {
  Future<void> sendOtp(String phoneNumber);

  Future<UserModel> verifyOtp({
    required String phoneNumber,
    required String otpCode,
    required UserRole role,
    required String displayName,
  });

  Future<void> signOut();
}

/// Local/demo SMS OTP authenticator for immediate testing without Firebase keys.
class MockPhoneAuthService implements AuthService {
  @override
  Future<void> sendOtp(String phoneNumber) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<UserModel> verifyOtp({
    required String phoneNumber,
    required String otpCode,
    required UserRole role,
    required String displayName,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (otpCode.trim().length < 4) {
      throw ArgumentError('Enter at least a 4-digit OTP code.');
    }

    return UserModel(
      id: role == UserRole.vendor ? 'vendor-1' : 'buyer-1',
      name: displayName.trim().isEmpty
          ? (role == UserRole.vendor ? 'Ate Maria (Vendor)' : 'Juan Dela Cruz')
          : displayName.trim(),
      phoneNumber: phoneNumber.trim(),
      role: role,
      stallId: role == UserRole.vendor ? 'stall-1' : null,
    );
  }

  @override
  Future<void> signOut() async {}
}
