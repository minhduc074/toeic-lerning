import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'audio_media_store.dart';

/// Web audio cache. Blob URLs let the normal HTML audio element play fully
/// preloaded bytes without fetching the same media again from Storage.
class AudioMediaStoreImpl implements AudioMediaStore {
  final _urls = <String, String>{};

  @override
  Future<String?> get(String key) async => _urls[key];

  @override
  Future<String> put(String key, Uint8List bytes, String contentType) async {
    final existing = _urls[key];
    if (existing != null) return existing;

    final blob = web.Blob(
      <JSUint8Array>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: contentType),
    );
    final url = web.URL.createObjectURL(blob);
    _urls[key] = url;
    return url;
  }
}
