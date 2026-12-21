import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Handles Firebase Email/Password and Google (Gmail) SSO authentication.
class FirebaseAuthService {
  bool _googleInitialized = false;

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  FirebaseAuth? get _auth => isFirebaseReady ? FirebaseAuth.instance : null;

  /// Returns the persisted signed-in Firebase user, if any.
  ({String name, String email})? get currentUser {
    final user = _auth?.currentUser;
    if (user == null) return null;
    final email = user.email ?? '';
    final name = (user.displayName != null && user.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim()
        : (email.isNotEmpty ? email.split('@').first : 'User');
    return (name: name, email: email);
  }

  static const String _webServerClientId =
      '1008034474381-897gffj5dv6l9kapnojlgknu8ro2luf5.apps.googleusercontent.com';

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized || kIsWeb) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: _webServerClientId,
    );
    _googleInitialized = true;
  }

  /// Signs in using Google / Gmail SSO on Mobile and Web.
  Future<({String name, String email})?> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) return null;

    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      final cred = await auth.signInWithPopup(provider);
      final user = cred.user;
      if (user == null) return null;
      return (
        name: user.displayName ?? 'Google User',
        email: user.email ?? '',
      );
    }

    await _ensureGoogleInitialized();
    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuth = googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );
    final userCred = await auth.signInWithCredential(credential);
    final user = userCred.user;
    if (user == null) return null;
    return (
      name: user.displayName ?? googleUser.displayName ?? 'Google User',
      email: user.email ?? googleUser.email,
    );
  }

  Future<({String name, String email})?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) return null;
    final cred = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) return null;
    return (
      name: user.displayName ?? email.split('@').first,
      email: user.email ?? email.trim(),
    );
  }

  Future<({String name, String email})?> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) return null;
    final cred = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) return null;
    await user.updateDisplayName(name.trim());
    return (
      name: name.trim(),
      email: user.email ?? email.trim(),
    );
  }

  Future<void> signOut() async {
    final auth = _auth;
    if (auth == null) return;
    if (!kIsWeb && _googleInitialized) {
      await GoogleSignIn.instance.signOut();
    }
    await auth.signOut();
  }
}
