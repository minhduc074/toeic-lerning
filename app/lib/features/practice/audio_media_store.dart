import 'dart:typed_data';

/// Platform-specific persistent media storage used by the practice media cache.
/// Keys are opaque cache-safe strings chosen by the caller (they carry the file
/// extension). Audio is served as a playable URI; images are read back as bytes.
abstract interface class AudioMediaStore {
  Future<String?> get(String key);

  Future<String> put(String key, Uint8List bytes, String contentType);

  Future<Uint8List?> getBytes(String key);

  Future<void> putBytes(String key, Uint8List bytes);
}
