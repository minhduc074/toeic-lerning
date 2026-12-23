import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the random-session exam scope per part on this device.
class ScopeStore {
  static const _prefix = 'randomScope.v1';

  static String _key(int part) => '$_prefix.$part';

  static Future<Set<String>> load(int part) async {
    final prefs = await SharedPreferences.getInstance();
    return {...?prefs.getStringList(_key(part))};
  }

  static Future<void> save(int part, Set<String> testIds) async {
    final prefs = await SharedPreferences.getInstance();
    if (testIds.isEmpty) {
      await prefs.remove(_key(part));
      return;
    }
    final sorted = testIds.toList()..sort();
    await prefs.setStringList(_key(part), sorted);
  }
}
