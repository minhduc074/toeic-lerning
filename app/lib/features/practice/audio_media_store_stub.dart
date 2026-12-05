import 'dart:typed_data';

import 'audio_media_store.dart';

class AudioMediaStoreImpl implements AudioMediaStore {
  @override
  Future<String?> get(String key) =>
      throw UnsupportedError('Audio media store is not supported here');

  @override
  Future<String> put(String key, Uint8List bytes, String contentType) =>
      throw UnsupportedError('Audio media store is not supported here');
}
