import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// The user closed the Apple sign-in sheet; not an error to show.
class AuthCancelledException implements Exception {
  const AuthCancelledException();
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Current user
  User? get currentUser => _auth.currentUser;

  // Sign in with email and password
  Future<UserCredential> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Register with email and password
  Future<UserCredential> registerWithEmailPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Update display name if provided
      if (displayName != null && displayName.isNotEmpty) {
        await credential.user?.updateDisplayName(displayName);
      }

      // Create Firestore user document immediately to avoid race conditions with display name
      final uid = credential.user!.uid;
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'user_id': uid,
        'total_conversations': 0,
        'total_time_minutes': 0,
        'used_time_minutes': 0,
        'weekly_xp': 0,
        'current_level': 'beginner',
        'completed_scenarios': [],
        'display_name': displayName ?? email.split('@')[0],
        'email': email.trim(),
        'last_active': FieldValue.serverTimestamp(),
        'created_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Sign in with Apple (iOS). Creates the Firestore profile on first sign-in.
  // Throws [AuthCancelledException] when the user closes the Apple sheet.
  Future<UserCredential> signInWithApple() async {
    try {
      final provider =
          AppleAuthProvider()
            ..addScope('email')
            ..addScope('name');
      final credential = await _auth.signInWithProvider(provider);
      final user = credential.user!;

      // Apple shares the name only on the very first sign-in; keep a fallback.
      final displayName = _displayNameFor(user);
      if ((user.displayName ?? '').isEmpty) {
        await user.updateDisplayName(displayName);
      }
      await _ensureUserDocument(user, displayName);

      return credential;
    } on FirebaseAuthException catch (e) {
      if (_isCancellation(e)) throw const AuthCancelledException();
      throw _handleAuthException(e);
    }
  }

  bool _hasProvider(String id) =>
      _auth.currentUser?.providerData.any((p) => p.providerId == id) ?? false;

  bool get needsPasswordToDelete =>
      !_hasProvider('apple.com') && _hasProvider('password');

  // Re-authenticates before deletion: Firebase refuses to delete an account
  // whose last login is old. Call before deleting the Firestore data so a wrong
  // password or a cancelled prompt deletes nothing.
  // Apple also requires revoking its token when an Apple account is deleted.
  Future<void> prepareAccountDeletion({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) return;
    if (needsPasswordToDelete) {
      try {
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(
            email: user.email!,
            password: password ?? '',
          ),
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'invalid-credential') {
          throw 'Incorrect password. Please try again.';
        }
        throw _handleAuthException(e);
      }
      return;
    }
    if (!_hasProvider('apple.com')) return;
    final UserCredential reauth;
    try {
      reauth = await user.reauthenticateWithProvider(AppleAuthProvider());
    } on FirebaseAuthException catch (e) {
      if (_isCancellation(e)) throw const AuthCancelledException();
      throw _handleAuthException(e);
    }
    // A failed revocation must not block deletion: the user still has to be
    // able to delete their account (App Store guideline 5.1.1(v)).
    final code = reauth.additionalUserInfo?.authorizationCode;
    if (code == null) {
      debugPrint('Apple token revocation skipped: no authorization code');
      return;
    }
    try {
      await _auth.revokeTokenWithAuthorizationCode(code);
    } catch (e) {
      debugPrint('Apple token revocation failed, continuing deletion: $e');
    }
  }

  String _displayNameFor(User user) {
    final name = user.displayName;
    if (name != null && name.isNotEmpty) return name;
    final email = user.email;
    // Hidden Apple emails (privaterelay) make a meaningless name.
    if (email != null && !email.endsWith('privaterelay.appleid.com')) {
      return email.split('@')[0];
    }
    return 'Learner';
  }

  Future<void> _ensureUserDocument(User user, String displayName) async {
    final doc = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snapshot = await doc.get();
    if (snapshot.exists) return; // returning user: keep their progress
    await doc.set({
      'user_id': user.uid,
      'total_conversations': 0,
      'total_time_minutes': 0,
      'used_time_minutes': 0,
      'weekly_xp': 0,
      'current_level': 'beginner',
      'completed_scenarios': [],
      'display_name': displayName,
      'email': user.email ?? '',
      'last_active': FieldValue.serverTimestamp(),
      'created_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  bool _isCancellation(FirebaseAuthException e) {
    const codes = {'canceled', 'cancelled', 'web-context-canceled', 'user-cancelled'};
    return codes.contains(e.code) || (e.message ?? '').contains('1001');
  }

  // Send email verification
  Future<void> sendEmailVerification() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Check if email is verified
  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  // Reload user to get updated email verification status
  Future<void> reloadUser() async {
    await _auth.currentUser?.reload();
  }

  // Update profile
  Future<void> updateProfile({String? displayName, String? photoURL}) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        if (displayName != null) await user.updateDisplayName(displayName);
        if (photoURL != null) await user.updatePhotoURL(photoURL);
        await user.reload();
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Delete account
  Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Password reset
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Handle Firebase Auth exceptions
  String _handleAuthException(FirebaseAuthException e) {
    debugPrint('FirebaseAuthException: ${e.code}');
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'This email address is already in use.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'account-exists-with-different-credential':
        return 'This email is already registered. Log in with your email and password.';
      case 'operation-not-allowed':
        return 'Sign in with Apple is not enabled yet. Please use email.';
      default:
        return 'An error occurred. Please try again.';
    }
  }
}
