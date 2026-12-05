import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'audio_media_store.dart';

/// Native audio cache. Files are keyed by the immutable Storage path hash, so
/// a cached object is never revalidated; replacing media requires a new path.
class AudioMediaStoreImpl implements AudioMediaStore {
  Directory? _dir;

  Future<File> _fileFor(String key) async {
    if (_dir == null) {
      final root = await getTemporaryDirectory();
      _dir = Directory('${root.path}/toeic_audio_cache');
    }
    final dir = _dir!;
    if (!dir.existsSync()) await dir.create(recursive: true);
    return File('${dir.path}/$key.mp3');
  }

  @override
  Future<String?> get(String key) async {
    final file = await _fileFor(key);
    if (!file.existsSync() || file.lengthSync() == 0) return null;
    return Uri.file(file.path).toString();
  }

  @override
  Future<String> put(String key, Uint8List bytes, String contentType) async {
    final file = await _fileFor(key);
    final cached = await get(key);
    if (cached != null) return cached;

    final tmp = File('${file.path}.part');
    await tmp.writeAsBytes(bytes, flush: true);
    if (file.existsSync()) await file.delete();
    await tmp.rename(file.path);
    return Uri.file(file.path).toString();
  }
}
