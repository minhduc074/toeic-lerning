import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'offline_pack.dart';
import 'offline_pack_store.dart';

/// Android/native offline pack store: plain files inside the app's private
/// support directory (`offline_packs/<testId>_<section>/`). Downloads write to
/// a temp directory first and are renamed into place on commit.
class OfflinePackStoreImpl implements OfflinePackStore {
  OfflinePackStoreImpl({Directory? root}) : _root = root;

  Directory? _root;
  final _packs = <String, OfflinePackData>{};
  final _media = <String, File>{};

  Future<Directory> _rootDir() async {
    final cached = _root;
    if (cached != null) {
      if (!cached.existsSync()) cached.createSync(recursive: true);
      return cached;
    }
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/offline_packs');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    _root = dir;
    return dir;
  }

  Directory _packDir(OfflinePackKey key) => Directory(
    '${_root!.path}/${key.testId}_${key.section.name}',
  );

  void _index(Iterable<OfflinePackData> packs) {
    _packs.clear();
    _media.clear();
    for (final pack in packs) {
      _packs[pack.key.id] = pack;
      for (final ref in pack.media) {
        _media[ref.path] = File(
          '${_packDir(pack.key).path}/media/${offlineMediaFileName(ref)}',
        );
      }
    }
  }

  @override
  Future<List<OfflinePackData>> init() async {
    final root = await _rootDir();
    final packs = <OfflinePackData>[];
    for (final entry in root.listSync()) {
      if (entry is! Directory) continue;
      final name = entry.path.split(Platform.pathSeparator).last;
      if (name.startsWith('.tmp')) {
        try {
          entry.deleteSync(recursive: true);
        } catch (_) {}
        continue;
      }
      final manifest = File('${entry.path}/manifest.json');
      if (!manifest.existsSync()) continue;
      try {
        final decoded = jsonDecode(manifest.readAsStringSync());
        packs.add(
          OfflinePackData.fromManifestJson(
            (decoded as Map).cast<String, dynamic>(),
          ),
        );
      } catch (_) {
        // Corrupt/incomplete pack directories are ignored (re-download fixes).
      }
    }
    _index(packs);
    return packs;
  }

  @override
  Future<OfflinePackWriter> beginWrite(OfflinePackKey key) async {
    final root = await _rootDir();
    final dir = Directory(
      '${root.path}/.tmp_${key.testId}_${key.section.name}_'
      '${DateTime.now().microsecondsSinceEpoch}',
    );
    Directory('${dir.path}/media').createSync(recursive: true);
    return _IoWriter(this, dir);
  }

  @override
  Future<void> deletePack(OfflinePackKey key) async {
    final pack = _packs.remove(key.id);
    if (pack != null) {
      for (final ref in pack.media) {
        _media.remove(ref.path);
      }
    }
    final dir = _packDir(key);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }

  @override
  Future<Uint8List?> readMediaBytes(String storagePath) async {
    final file = _media[storagePath];
    if (file == null || !file.existsSync()) return null;
    return file.readAsBytes();
  }

  @override
  Future<String?> mediaUri(String storagePath) async {
    final file = _media[storagePath];
    if (file == null || !file.existsSync()) return null;
    return Uri.file(file.path).toString();
  }

  @override
  void releaseMediaCache() {}

  @override
  Future<int> totalBytes() async =>
      _packs.values.fold<int>(0, (sum, pack) => sum + pack.meta.sizeBytes);

  void _commit(OfflinePackData pack, Directory tempDir) {
    final finalDir = _packDir(pack.key);
    final manifest = File('${tempDir.path}/manifest.json');
    manifest.writeAsStringSync(jsonEncode(pack.toManifestJson()), flush: true);

    Directory? oldDir;
    if (finalDir.existsSync()) {
      oldDir = Directory('${finalDir.path}.old_${DateTime.now().microsecondsSinceEpoch}');
      finalDir.renameSync(oldDir.path);
    }
    try {
      tempDir.renameSync(finalDir.path);
    } catch (_) {
      if (oldDir != null && oldDir.existsSync() && !finalDir.existsSync()) {
        oldDir.renameSync(finalDir.path);
      }
      rethrow;
    }
    if (oldDir != null && oldDir.existsSync()) {
      oldDir.deleteSync(recursive: true);
    }

    final old = _packs[pack.key.id];
    if (old != null) {
      for (final ref in old.media) {
        _media.remove(ref.path);
      }
    }
    _packs[pack.key.id] = pack;
    for (final ref in pack.media) {
      _media[ref.path] = File(
        '${finalDir.path}/media/${offlineMediaFileName(ref)}',
      );
    }
  }
}

class _IoWriter implements OfflinePackWriter {
  _IoWriter(this._store, this._dir);

  final OfflinePackStoreImpl _store;
  final Directory _dir;
  final _refs = <OfflineMediaRef>[];
  bool _closed = false;

  @override
  List<OfflineMediaRef> get media => List.unmodifiable(_refs);

  @override
  Future<void> addMedia(String storagePath, Uint8List bytes) async {
    if (_closed) throw StateError('Writer is closed');
    final ref = OfflineMediaRef(
      path: storagePath,
      sha256: offlineMediaHash(storagePath),
      size: bytes.length,
      contentType: offlineContentTypeFor(storagePath),
    );
    final file = File('${_dir.path}/media/${offlineMediaFileName(ref)}');
    await file.writeAsBytes(bytes, flush: true);
    _refs.add(ref);
  }

  @override
  Future<void> commit(OfflinePackData pack) async {
    if (_closed) throw StateError('Writer is closed');
    _closed = true;
    _store._commit(pack, _dir);
  }

  @override
  Future<void> abort() async {
    _closed = true;
    _refs.clear();
    if (_dir.existsSync()) _dir.deleteSync(recursive: true);
  }
}
