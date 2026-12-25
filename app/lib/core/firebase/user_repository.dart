import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

/// Reads/writes the `users` collection.
class UserRepository {
  const UserRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  /// Create the user doc on first sign-in, else refresh lastActiveAt.
  Future<void> ensureUserDoc(User user) async {
    final ref = _doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) {
      await ref.update({'lastActiveAt': FieldValue.serverTimestamp()});
      return;
    }
    await ref.set({
      'displayName': user.displayName,
      'photoUrl': user.photoURL,
      'settings': const UserSettings().toJson(),
      'stats': {'byPart': <String, dynamic>{}, 'streak': 0},
      'createdAt': FieldValue.serverTimestamp(),
      'lastActiveAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<AppUser> watch(String uid) =>
      _doc(uid).snapshots().map(AppUser.fromDoc);

  Future<void> updateSettings(String uid, UserSettings settings) =>
      _doc(uid).update({'settings': settings.toJson()});

  Future<void> updateProfile(String uid, {String? displayName}) =>
      _doc(uid).update({
        if (displayName != null) 'displayName': displayName.trim(),
        'lastActiveAt': FieldValue.serverTimestamp(),
      });

  /// One-way: the exam section stays unlocked for this account.
  Future<void> setExamsUnlocked(String uid) =>
      _doc(uid).update({'examsUnlocked': true});
}
