import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<bool> lockLandscape() async {
  try {
    await web.window.screen.orientation.lock('landscape').toDart;
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> unlockOrientation() async {
  try {
    web.window.screen.orientation.unlock();
  } catch (_) {
    // Not every browser exposes the Screen Orientation API.
  }
  return true;
}
