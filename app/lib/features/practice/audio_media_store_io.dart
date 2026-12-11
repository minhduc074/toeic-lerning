import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'audio_media_store.dart';

/// Native media cache (audio + images). Files are keyed by the immutable Storage
/// path hash, so a cached object is never revalidated; replacing media requires
/// a new path. Least-recently-used files are evicted past [maxBytes].
class AudioMediaStoreImpl implements AudioMediaStore {
  static const maxBytes = 300 * 1024 * 1024;

  Directory? _dir;

  Future<File> _fileFor(String key) async {
    if (_dir == null) {
      final root = await getTemporaryDirectory();
      _dir = Directory('${root.path}/toeic_audio_cache');
    }
    final dir = _dir!;
    if (!dir.existsSync()) await dir.create(recursive: true);
    return File('${dir.path}/$key');
  }

  Future<File?> _hit(String key) async {
    final file = await _fileFor(key);
    if (!file.existsSync() || file.lengthSync() == 0) return null;
    await file.setLastModified(DateTime.now());
    return file;
  }

  @override
  Future<String?> get(String key) async {
    final file = await _hit(key);
    return file == null ? null : Uri.file(file.path).toString();
  }

  @override
  Future<String> put(String key, Uint8List bytes, String contentType) async {
    await putBytes(key, bytes);
    return Uri.file((await _fileFor(key)).path).toString();
  }

  @override
  Future<Uint8List?> getBytes(String key) async =>
      (await _hit(key))?.readAsBytes();

  @override
  Future<void> putBytes(String key, Uint8List bytes) async {
    final file = await _fileFor(key);
    if (await _hit(key) != null) return;

    final tmp = File('${file.path}.part');
    await tmp.writeAsBytes(bytes, flush: true);
    if (file.existsSync()) await file.delete();
    await tmp.rename(file.path);
    _evict();
  }

  void _evict() {
    final files = [
      for (final e in _dir!.listSync())
        if (e is File && !e.path.endsWith('.part')) e,
    ];
    final stats = {for (final f in files) f: f.statSync()};
    var total = stats.values.fold(0, (sum, s) => sum + s.size);
    files.sort((a, b) => stats[a]!.modified.compareTo(stats[b]!.modified));
    for (final f in files) {
      if (total <= maxBytes) break;
      total -= stats[f]!.size;
      f.deleteSync();
    }
  }
}
