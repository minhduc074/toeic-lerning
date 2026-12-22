import 'dart:typed_data';

import 'offline_pack.dart';
import 'offline_pack_store.dart';

/// In-memory store used by tests and as the safe default provider when no
/// platform store was configured (widget tests).
class OfflinePackStoreImpl implements OfflinePackStore {
  final _packs = <String, OfflinePackData>{};
  final _media = <String, Uint8List>{};

  @override
  Future<List<OfflinePackData>> init() async => _packs.values.toList();

  @override
  Future<OfflinePackWriter> beginWrite(OfflinePackKey key) async =>
      _MemoryWriter(this);

  @override
  Future<void> deletePack(OfflinePackKey key) async {
    final pack = _packs.remove(key.id);
    if (pack == null) return;
    for (final ref in pack.media) {
      _media.remove(ref.path);
    }
  }

  @override
  Future<Uint8List?> readMediaBytes(String storagePath) async =>
      _media[storagePath];

  @override
  Future<String?> mediaUri(String storagePath) async =>
      _media.containsKey(storagePath) ? 'memory:$storagePath' : null;

  @override
  void releaseMediaCache() {}

  @override
  Future<int> totalBytes() async => _packs.values.fold<int>(
    0,
    (sum, pack) => sum + pack.meta.sizeBytes,
  );

  void _commit(OfflinePackData pack) {
    final old = _packs[pack.key.id];
    if (old != null) {
      for (final ref in old.media) {
        _media.remove(ref.path);
      }
    }
    _packs[pack.key.id] = pack;
  }

  void _putMedia(String path, Uint8List bytes) => _media[path] = bytes;
}

class _MemoryWriter implements OfflinePackWriter {
  _MemoryWriter(this._store);

  final OfflinePackStoreImpl _store;
  final _refs = <OfflineMediaRef>[];
  final _pending = <String, Uint8List>{};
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
    _refs.add(ref);
    _pending[storagePath] = bytes;
  }

  @override
  Future<void> commit(OfflinePackData pack) async {
    if (_closed) throw StateError('Writer is closed');
    _closed = true;
    for (final entry in _pending.entries) {
      _store._putMedia(entry.key, entry.value);
    }
    _store._commit(pack);
  }

  @override
  Future<void> abort() async {
    _closed = true;
    _refs.clear();
    _pending.clear();
  }
}
