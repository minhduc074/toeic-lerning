import 'dart:typed_data';

/// Platform-specific persistent playable-audio storage used by the practice
/// media cache. Keys are opaque cache-safe strings chosen by the caller.
abstract interface class AudioMediaStore {
  Future<String?> get(String key);

  Future<String> put(String key, Uint8List bytes, String contentType);
}
