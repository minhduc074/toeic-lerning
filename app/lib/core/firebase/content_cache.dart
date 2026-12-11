import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Version-gated Firestore cache for public, published question content.
///
/// User-owned documents must continue to use normal server-backed reads.
class FirestoreContentCache {
  FirestoreContentCache(this._db);

  static const _keyPrefix = 'firestore.content-cache.v1';

  final FirebaseFirestore _db;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _versionSubscription;
  Future<int?>? _versionFuture;
  int? _observedVersion;
  bool _serverVersionKnown = false;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<int?> _currentVersion() async {
    if (_serverVersionKnown) return _observedVersion;
    final initial = await (_versionFuture ??= _watchCurrentVersion());
    return _serverVersionKnown ? _observedVersion : initial;
  }

  Future<int?> _watchCurrentVersion() async {
    final prefs = await _prefs;
    final ref = _db.collection('meta').doc('contentVersion');
    final firstServerSnapshot = Completer<int?>();
    _versionSubscription = ref
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) {
            final version = snapshot.exists ? _readVersion(snapshot.data()) : 0;
            if (snapshot.metadata.isFromCache) {
              if (!_serverVersionKnown) _observedVersion ??= version;
              return;
            }
            _observedVersion = version;
            _serverVersionKnown = true;
            if (version != null) {
              unawaited(prefs.setInt('$_keyPrefix.version', version));
            }
            if (!firstServerSnapshot.isCompleted) {
              firstServerSnapshot.complete(version);
            }
          },
          onError: (Object _) {
            if (!firstServerSnapshot.isCompleted) {
              firstServerSnapshot.complete(
                _observedVersion ?? prefs.getInt('$_keyPrefix.version'),
              );
            }
          },
        );
    return firstServerSnapshot.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () => _observedVersion ?? prefs.getInt('$_keyPrefix.version'),
    );
  }

  Future<void> dispose() async {
    await _versionSubscription?.cancel();
  }

  int? _readVersion(Map<String, dynamic>? data) {
    final value = data?['version'];
    return value is int ? value : int.tryParse('$value');
  }

  String _versionKey(String key) => '$_keyPrefix:$key:version';
  String _existsKey(String key) => '$_keyPrefix:$key:exists';

  Future<bool?> _cachedExistence(String key, int? version) async {
    if (version == null) return null;
    final prefs = await _prefs;
    if (prefs.getInt(_versionKey(key)) != version) return null;
    return prefs.getBool(_existsKey(key));
  }

  Future<void> _recordServerDocument(
    String key,
    int? version,
    bool exists,
  ) async {
    if (version == null) return;
    final prefs = await _prefs;
    await prefs.setBool(_existsKey(key), exists);
    await prefs.setInt(_versionKey(key), version);
  }

  /// Reads a known metadata document from cache only if it was fetched from the
  /// server at the same content version; otherwise refreshes it from server.
  Future<DocumentSnapshot<Map<String, dynamic>>> getDocument(
    DocumentReference<Map<String, dynamic>> ref, {
    required String cacheKey,
  }) async {
    final version = await _currentVersion();
    final expectedExists = await _cachedExistence(cacheKey, version);
    if (expectedExists != null) {
      try {
        final cached = await ref.get(const GetOptions(source: Source.cache));
        if (cached.exists == expectedExists &&
            await _currentVersion() == version) {
          return cached;
        }
      } catch (_) {
        // Missing/evicted cache entries are fetched from the server below.
      }
    }

    final fresh = await ref.get(const GetOptions(source: Source.server));
    await _recordServerDocument(cacheKey, version, fresh.exists);
    if (await _currentVersion() != version) {
      return getDocument(ref, cacheKey: cacheKey);
    }
    return fresh;
  }

  /// Reads a query from cache only after a complete server result for the same
  /// query and content version has been recorded. The ID comparison detects
  /// partial/evicted query results and falls back to server.
  Future<QuerySnapshot<Map<String, dynamic>>> getQuery(
    Query<Map<String, dynamic>> query, {
    required String cacheKey,
  }) async {
    final version = await _currentVersion();
    final prefs = await _prefs;
    final versionKey = _versionKey('query:$cacheKey');
    final idsKey = '$_keyPrefix:query:$cacheKey:ids';

    if (version != null && prefs.getInt(versionKey) == version) {
      final expectedIds = prefs.getStringList(idsKey);
      if (expectedIds != null) {
        try {
          final cached = await query.get(
            const GetOptions(source: Source.cache),
          );
          final cachedIds = cached.docs.map((doc) => doc.id).toSet();
          if (cachedIds.length == expectedIds.length &&
              cachedIds.containsAll(expectedIds) &&
              await _currentVersion() == version) {
            return cached;
          }
        } catch (_) {
          // Cache misses and incomplete results fall through to server.
        }
      }
    }

    final fresh = await query.get(const GetOptions(source: Source.server));
    if (version != null) {
      final ids = fresh.docs.map((doc) => doc.id).toList()..sort();
      await prefs.setStringList(idsKey, ids);
      await prefs.setInt(versionKey, version);
    }
    if (await _currentVersion() != version) {
      return getQuery(query, cacheKey: cacheKey);
    }
    return fresh;
  }

  /// Reads requested question groups from cache when their individual
  /// server-read stamps match the current content version. Missing cache
  /// entries are fetched in Firestore's `whereIn` batch sizes.
  Future<List<DocumentSnapshot<Map<String, dynamic>>>> getDocumentsByIds(
    CollectionReference<Map<String, dynamic>> collection,
    List<String> ids,
  ) async {
    if (ids.isEmpty) return const [];
    final version = await _currentVersion();
    final known = <String, bool>{};
    final remoteIds = <String>[];
    final result = <String, DocumentSnapshot<Map<String, dynamic>>>{};

    for (final id in ids.toSet()) {
      final exists = await _cachedExistence('questionGroups/$id', version);
      if (exists == null) {
        remoteIds.add(id);
      } else {
        known[id] = exists;
      }
    }

    final cacheCandidates = known.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
    for (var start = 0; start < cacheCandidates.length; start += 30) {
      final chunk = cacheCandidates.sublist(
        start,
        start + 30 > cacheCandidates.length
            ? cacheCandidates.length
            : start + 30,
      );
      try {
        final cached = await collection
            .where(FieldPath.documentId, whereIn: chunk)
            .get(const GetOptions(source: Source.cache));
        for (final doc in cached.docs) {
          result[doc.id] = doc;
        }
        final returned = cached.docs.map((doc) => doc.id).toSet();
        remoteIds.addAll(chunk.where((id) => !returned.contains(id)));
      } catch (_) {
        remoteIds.addAll(chunk);
      }
    }

    for (var start = 0; start < remoteIds.length; start += 30) {
      final chunk = remoteIds.sublist(
        start,
        start + 30 > remoteIds.length ? remoteIds.length : start + 30,
      );
      final fresh = await collection
          .where(FieldPath.documentId, whereIn: chunk)
          .get(const GetOptions(source: Source.server));
      final found = {for (final doc in fresh.docs) doc.id: doc};
      result.addAll(found);
      for (final id in chunk) {
        await _recordServerDocument(
          'questionGroups/$id',
          version,
          found.containsKey(id),
        );
      }
    }

    if (await _currentVersion() != version) {
      return getDocumentsByIds(collection, ids);
    }
    return [
      for (final id in ids)
        if (result[id] != null) result[id]!,
    ];
  }
}
