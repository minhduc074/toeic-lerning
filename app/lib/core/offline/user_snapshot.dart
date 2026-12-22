import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';

/// Small local copy of the user's profile/gate/stats so the app can open
/// straight into downloaded content while offline (Firestore may have no
/// cached user document on a cold start).
class LocalUserSnapshotStore {
  static const _prefix = 'offline.user.v1';

  String _key(String uid) => '$_prefix.$uid';

  Future<AppUser?> load(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(uid));
      if (raw == null) return null;
      return AppUser.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  Future<void> save(AppUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(user.uid), jsonEncode(user.toJson()));
    } catch (_) {
      // Local snapshot is best-effort (e.g. widget tests without prefs).
    }
  }

  Future<void> clear(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(uid));
    } catch (_) {}
  }
}
