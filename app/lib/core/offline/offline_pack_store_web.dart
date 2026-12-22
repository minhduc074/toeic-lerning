import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'offline_pack.dart';
import 'offline_pack_crypto.dart';
import 'offline_pack_store.dart';

/// Web offline pack store: IndexedDB records whose manifest index and each
/// media entry are encrypted with AES-256-GCM (Web Crypto). Media blobs are
/// sliced and decrypted lazily when a question needs them.
class OfflinePackStoreImpl implements OfflinePackStore {
  static const _dbName = 'toeic_offline_v1';
  static const _storeName = 'packs';
  static const _nonceLength = 12;

  web.IDBDatabase? _db;
  final _packs = <String, OfflinePackData>{};
  final _media = <String, _WebMediaRef>{};
  final _cryptoKeys = <String, Future<web.CryptoKey>>{};
  final _blobUrls = <String, String>{};

  Future<web.IDBDatabase> _openDb() async {
    final existing = _db;
    if (existing != null) return existing;
    final request = web.window.indexedDB.open(_dbName, 1);
    request.onupgradeneeded = ((web.Event _) {
      final db = request.result as web.IDBDatabase;
      if (!db.objectStoreNames.contains(_storeName)) {
        db.createObjectStore(_storeName);
      }
    }).toJS;
    final db = await _waitRequest(request) as web.IDBDatabase;
    _db = db;
    return db;
  }

  Future<JSAny?> _waitRequest(web.IDBRequest request) {
    final completer = Completer<JSAny?>();
    request.onsuccess = ((web.Event _) {
      if (!completer.isCompleted) completer.complete(request.result);
    }).toJS;
    request.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError(
            'IndexedDB error: ${request.error?.message ?? 'unknown'}',
          ),
        );
      }
    }).toJS;
    return completer.future;
  }

  Future<void> _waitTransaction(web.IDBTransaction tx) {
    final completer = Completer<void>();
    tx.oncomplete = ((web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;
    tx.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError(
            'IndexedDB transaction failed: ${tx.error?.message ?? ''}',
          ),
        );
      }
    }).toJS;
    tx.onabort = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('IndexedDB transaction aborted'));
      }
    }).toJS;
    return completer.future;
  }

  Future<web.CryptoKey> _keyFor(String keyId, Uint8List keyBytes) =>
      _cryptoKeys.putIfAbsent(keyId, () async {
        final algorithm = JSObject()..setProperty('name'.toJS, 'AES-GCM'.toJS);
        final usages = <JSString>['encrypt'.toJS, 'decrypt'.toJS].toJS;
        return web.window.crypto.subtle
            .importKey('raw', keyBytes.toJS, algorithm, false, usages)
            .toDart;
      });

  Uint8List _randomBytes(int length) {
    final buffer = Uint8List(length);
    final filled = web.window.crypto.getRandomValues(buffer.toJS);
    return (filled as JSUint8Array).toDart;
  }

  JSObject _gcmAlgorithm(Uint8List nonce) =>
      JSObject()
        ..setProperty('name'.toJS, 'AES-GCM'.toJS)
        ..setProperty('iv'.toJS, nonce.toJS);

  Future<Uint8List> _encrypt(
    String keyId,
    Uint8List keyBytes,
    Uint8List plaintext,
  ) async {
    final key = await _keyFor(keyId, keyBytes);
    final nonce = _randomBytes(_nonceLength);
    final result = await web.window.crypto.subtle
        .encrypt(_gcmAlgorithm(nonce), key, plaintext.toJS)
        .toDart;
    final cipher = (result as JSArrayBuffer).toDart.asUint8List();
    final out = Uint8List(_nonceLength + cipher.length);
    out.setRange(0, _nonceLength, nonce);
    out.setRange(_nonceLength, out.length, cipher);
    return out;
  }

  Future<Uint8List> _decrypt(
    String keyId,
    Uint8List keyBytes,
    Uint8List nonceAndCipher,
  ) async {
    if (nonceAndCipher.length <= _nonceLength) {
      throw const FormatException('Encrypted pack entry is truncated');
    }
    final key = await _keyFor(keyId, keyBytes);
    final nonce = Uint8List.sublistView(nonceAndCipher, 0, _nonceLength);
    final cipher = Uint8List.sublistView(
      nonceAndCipher,
      _nonceLength,
    );
    final result = await web.window.crypto.subtle
        .decrypt(_gcmAlgorithm(nonce), key, cipher.toJS)
        .toDart;
    return (result as JSArrayBuffer).toDart.asUint8List();
  }

  @override
  Future<List<OfflinePackData>> init() async {
    final db = await _openDb();
    final tx = db.transaction(_storeName.toJS, 'readonly');
    final request = tx.objectStore(_storeName).getAll();
    final raw = await _waitRequest(request);
    final packs = <OfflinePackData>[];
    _packs.clear();
    _media.clear();
    _cryptoKeys.clear();
    if (raw != null) {
      for (final value in (raw as JSArray<JSAny?>).toDart) {
        if (value == null) continue;
        try {
          final record = value as JSObject;
          final keyId = record.getProperty<JSString?>('keyId'.toJS)?.toDart;
          final key = offlinePackKeyFromId(keyId);
          final indexCipher = record.getProperty<JSUint8Array?>(
            'indexCipher'.toJS,
          );
          final data = record.getProperty<web.Blob?>('data'.toJS);
          if (key == null || keyId == null || indexCipher == null || data == null) {
            continue;
          }
          final keyBytes = offlinePackKeyBytes(key);
          final plain = await _decrypt(keyId, keyBytes, indexCipher.toDart);
          final decoded = jsonDecode(utf8.decode(plain));
          final pack = OfflinePackData.fromManifestJson(
            (decoded as Map).cast<String, dynamic>(),
          );
          _packs[pack.key.id] = pack;
          for (final ref in pack.media) {
            _media[ref.path] = _WebMediaRef(
              keyId: pack.key.id,
              keyBytes: keyBytes,
              blob: data,
              ref: ref,
            );
          }
          packs.add(pack);
        } catch (_) {
          // Corrupt/old-format records are skipped; re-downloading fixes them.
        }
      }
    }
    return packs;
  }

  @override
  Future<OfflinePackWriter> beginWrite(OfflinePackKey key) async =>
      _WebWriter(this, key);

  @override
  Future<void> deletePack(OfflinePackKey key) async {
    final db = await _openDb();
    final tx = db.transaction(_storeName.toJS, 'readwrite');
    final done = _waitTransaction(tx);
    tx.objectStore(_storeName).delete(key.id.toJS);
    await done;
    final pack = _packs.remove(key.id);
    _cryptoKeys.remove(key.id);
    if (pack != null) {
      for (final ref in pack.media) {
        _media.remove(ref.path);
        final url = _blobUrls.remove(ref.path);
        if (url != null) web.URL.revokeObjectURL(url);
      }
    }
  }

  @override
  Future<Uint8List?> readMediaBytes(String storagePath) async {
    final loc = _media[storagePath];
    if (loc == null) return null;
    final offset = loc.ref.offset;
    final length = loc.ref.length;
    if (offset == null || length == null) return null;
    final slice = loc.blob.slice(offset, offset + length);
    final raw = await slice.arrayBuffer().toDart;
    final bytes = raw.toDart.asUint8List();
    return _decrypt(loc.keyId, loc.keyBytes, bytes);
  }

  @override
  Future<String?> mediaUri(String storagePath) async {
    final cached = _blobUrls[storagePath];
    if (cached != null) return cached;
    final loc = _media[storagePath];
    if (loc == null) return null;
    final bytes = await readMediaBytes(storagePath);
    if (bytes == null) return null;
    final blob = web.Blob(
      <JSAny>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: loc.ref.contentType),
    );
    final url = web.URL.createObjectURL(blob);
    _blobUrls[storagePath] = url;
    return url;
  }

  @override
  void releaseMediaCache() {
    for (final url in _blobUrls.values) {
      web.URL.revokeObjectURL(url);
    }
    _blobUrls.clear();
  }

  @override
  Future<int> totalBytes() async =>
      _packs.values.fold<int>(0, (sum, pack) => sum + pack.meta.sizeBytes);

  Future<void> _commit(
    OfflinePackData pack,
    List<web.Blob> parts,
    Uint8List keyBytes,
  ) async {
    final keyId = pack.key.id;
    final indexCipher = await _encrypt(
      keyId,
      keyBytes,
      Uint8List.fromList(utf8.encode(jsonEncode(pack.toManifestJson()))),
    );
    final dataBlob = web.Blob(<JSAny>[...parts].toJS);
    final record = JSObject();
    record.setProperty('keyId'.toJS, keyId.toJS);
    record.setProperty('indexCipher'.toJS, indexCipher.toJS);
    record.setProperty('data'.toJS, dataBlob);

    final db = await _openDb();
    final tx = db.transaction(_storeName.toJS, 'readwrite');
    final done = _waitTransaction(tx);
    tx.objectStore(_storeName).put(record, keyId.toJS);
    await done;

    final old = _packs[keyId];
    if (old != null) {
      for (final ref in old.media) {
        _media.remove(ref.path);
        final url = _blobUrls.remove(ref.path);
        if (url != null) web.URL.revokeObjectURL(url);
      }
    }
    _packs[keyId] = pack;
    for (final ref in pack.media) {
      _media[ref.path] = _WebMediaRef(
        keyId: keyId,
        keyBytes: keyBytes,
        blob: dataBlob,
        ref: ref,
      );
    }
  }
}

class _WebMediaRef {
  const _WebMediaRef({
    required this.keyId,
    required this.keyBytes,
    required this.blob,
    required this.ref,
  });

  final String keyId;
  final Uint8List keyBytes;
  final web.Blob blob;
  final OfflineMediaRef ref;
}

class _WebWriter implements OfflinePackWriter {
  _WebWriter(this._store, this._key)
    : _keyBytes = offlinePackKeyBytes(_key);

  final OfflinePackStoreImpl _store;
  final OfflinePackKey _key;
  final Uint8List _keyBytes;
  final _refs = <OfflineMediaRef>[];
  final _parts = <web.Blob>[];
  int _offset = 0;
  bool _closed = false;

  @override
  List<OfflineMediaRef> get media => List.unmodifiable(_refs);

  @override
  Future<void> addMedia(String storagePath, Uint8List bytes) async {
    if (_closed) throw StateError('Writer is closed');
    final entry = await _store._encrypt(_key.id, _keyBytes, bytes);
    final ref = OfflineMediaRef(
      path: storagePath,
      sha256: offlineMediaHash(storagePath),
      size: bytes.length,
      contentType: offlineContentTypeFor(storagePath),
      offset: _offset,
      length: entry.length,
    );
    _offset += entry.length;
    _refs.add(ref);
    _parts.add(
      web.Blob(
        <JSAny>[entry.toJS].toJS,
        web.BlobPropertyBag(type: 'application/octet-stream'),
      ),
    );
  }

  @override
  Future<void> commit(OfflinePackData pack) async {
    if (_closed) throw StateError('Writer is closed');
    _closed = true;
    await _store._commit(pack, _parts, _keyBytes);
  }

  @override
  Future<void> abort() async {
    _closed = true;
    _refs.clear();
    _parts.clear();
  }
}
