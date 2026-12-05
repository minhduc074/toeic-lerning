import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

/// Thin wrapper over FirebaseAuth. Platform-aware Google sign-in:
/// web uses [signInWithPopup], Android uses the google_sign_in plugin.
class AuthRepository {
  const AuthRepository(this._auth);

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithGoogle() async {
    if (kIsWeb) {
      return _auth.signInWithPopup(GoogleAuthProvider());
    }
    await GoogleSignIn.instance.initialize();
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    return _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken));
  }

  Future<UserCredential> signInAnonymously() => _auth.signInAnonymously();

  Future<UserCredential> signInWithEmail(String email, String password,
          {bool createAccount = false}) =>
      createAccount
          ? _auth.createUserWithEmailAndPassword(
              email: email, password: password)
          : _auth.signInWithEmailAndPassword(
              email: email, password: password);

  Future<void> signOut() => _auth.signOut();
}
