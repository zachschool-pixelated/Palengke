import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';

enum AuthDestination { buyer, vendor, admin }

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

  Future<AuthDestination> getDestination();

  Future<bool> hasSignedInUser();

  String? get currentUserId;

  Future<String?> getVendorStallId();

  Future<void> signOut();
}

class FirebaseAuthService implements AuthGateway {
  static const _googleServerClientId =
      '168900776953-4v9fir6l2mns21lob1798sm9rgepakpm.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  Future<void>? _googleSignInInitialization;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _ensureUserProfile();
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
    await _ensureUserProfile();
  }

  @override
  Future<bool> signInWithGoogle() async {
    if (kIsWeb) {
      await _auth.signInWithPopup(GoogleAuthProvider());
      await _ensureUserProfile();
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
        await _ensureUserProfile();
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
      serverClientId: _googleServerClientId,
    );
  }

  Future<void> _ensureUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before creating a user profile.');
    }

    final profileRef = _firestore.collection('users').doc(user.uid);
    await _firestore.runTransaction((transaction) async {
      final profile = await transaction.get(profileRef);
      final now = DateTime.now().toIso8601String();
      if (profile.exists) {
        transaction.update(profileRef, {
          'email': user.email ?? '',
          'displayName': user.displayName ?? '',
          'lastSignInAt': now,
        });
      } else {
        transaction.set(profileRef, {
          'uid': user.uid,
          'email': user.email ?? '',
          'displayName': user.displayName ?? '',
          'role': 'buyer',
          'accountStatus': 'active',
          'createdAt': now,
          'lastSignInAt': now,
        });
      }
    });
  }

  @override
  Future<AuthDestination> getDestination() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No signed-in account was found.');
    }

    final profile = await _firestore.collection('users').doc(user.uid).get();
    final data = profile.data();
    if (data?['accountStatus'] == 'suspended') {
      throw StateError(
        'This account is suspended. Contact the PalengkeGo administrator.',
      );
    }
    final token = await user.getIdTokenResult();
    if (token.claims?['admin'] == true) return AuthDestination.admin;
    return data?['role'] == 'vendor'
        ? AuthDestination.vendor
        : AuthDestination.buyer;
  }

  @override
  Future<bool> hasSignedInUser() async => _auth.currentUser != null;

  @override
  String? get currentUserId => _auth.currentUser?.uid;

  @override
  Future<String?> getVendorStallId() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final profile = await _firestore.collection('users').doc(user.uid).get();
    return profile.data()?['stallId'] as String?;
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
