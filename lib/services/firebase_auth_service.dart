import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';

abstract interface class AuthGateway {
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<void> createAccount({
    required String displayName,
    required String email,
    required String password,
  });

  Future<bool> signInWithGoogle();

  Future<void> sendPasswordResetEmail(String email);

  Future<void> signOut();
}

class FirebaseAuthService implements AuthGateway {
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  Future<void>? _googleSignInInitialization;

  FirebaseAuth get _auth => FirebaseAuth.instance;

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> createAccount({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(displayName.trim());
  }

  @override
  Future<bool> signInWithGoogle() async {
    if (kIsWeb) {
      await _auth.signInWithPopup(GoogleAuthProvider());
      return true;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        await _initializeGoogleSignIn();
        final account = await _googleSignIn.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null) {
          throw StateError(
            'Google sign-in did not return an ID token. Check the OAuth '
            'client configuration for this app.',
          );
        }

        await _auth.signInWithCredential(
          GoogleAuthProvider.credential(idToken: idToken),
        );
        return true;
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
        throw UnsupportedError(
          'Google sign-in is not configured for this platform.',
        );
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'Google sign-in is not supported on this platform.',
        );
    }
  }

  Future<void> _initializeGoogleSignIn() {
    return _googleSignInInitialization ??= _googleSignIn.initialize(
      clientId: defaultTargetPlatform == TargetPlatform.iOS
          ? DefaultFirebaseOptions.ios.iosClientId
          : null,
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

String firebaseAuthErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'email-already-in-use':
      return 'An account already exists for this email.';
    case 'invalid-email':
      return 'Enter a valid email address.';
    case 'invalid-credential':
    case 'user-not-found':
    case 'wrong-password':
      return 'The email or password is incorrect.';
    case 'operation-not-allowed':
      return 'This sign-in method is not enabled in Firebase.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait and try again.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'weak-password':
      return 'Choose a stronger password with at least 6 characters.';
    case 'network-request-failed':
      return 'Could not connect. Check your internet connection and try again.';
    default:
      return error.message ?? 'Authentication failed. Please try again.';
  }
}
