import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'orientation_lock_stub.dart'
    if (dart.library.js_interop) 'orientation_lock_web.dart' as orientation;

/// Per-device preference: lock practice/review to landscape and use the
/// two-pane web layout for P3/P4/P7 (DESIGN §19).
const landscapeModePrefsKey = 'landscapeMode.v1';

final landscapeModeProvider =
    NotifierProvider<LandscapeModeController, bool>(
      LandscapeModeController.new,
    );

class LandscapeModeController extends Notifier<bool> {
  LandscapeModeController({this.initial = false});

  final bool initial;

  @override
  bool build() => initial;

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(landscapeModePrefsKey, enabled);
    } catch (_) {
      // Persistence is best-effort; the session still works.
    }
  }
}

/// Reads the saved preference before `runApp` so the first practice build
/// already has the right value.
Future<bool> readSavedLandscapeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(landscapeModePrefsKey) ?? false;
  } catch (_) {
    return false;
  }
}

/// Locks/unlocks the screen orientation. Returns true when the platform
/// accepted the request (web orientation lock needs fullscreen/PWA).
Future<bool> applyLandscapeOrientation(bool enabled) async {
  if (kIsWeb) {
    return enabled
        ? orientation.lockLandscape()
        : orientation.unlockOrientation();
  }
  await SystemChrome.setPreferredOrientations(
    enabled
        ? const [
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]
        : const [],
  );
  return true;
}
