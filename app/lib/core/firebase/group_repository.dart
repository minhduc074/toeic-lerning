import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/question_group.dart';

/// Reads `questionGroups` and resolves Storage download URLs.
class GroupRepository {
  GroupRepository(this._db, this._storage);

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  final _urlCache = <String, String>{};

  /// All published groups for a part, ordered by id (deterministic).
  Future<List<QuestionGroup>> publishedGroups(int part) async {
    final snap = await _db
        .collection('questionGroups')
        .where('part', isEqualTo: part)
        .where('status', isEqualTo: 'published')
        .get();
    final groups = snap.docs.map(QuestionGroup.fromDoc).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return groups;
  }

  /// Download URL for a storage path (audio/... or images/...), cached.
  Future<String> downloadUrl(String storagePath) async {
    final cached = _urlCache[storagePath];
    if (cached != null) return cached;
    final url = await _storage.ref(storagePath).getDownloadURL();
    _urlCache[storagePath] = url;
    return url;
  }
}
