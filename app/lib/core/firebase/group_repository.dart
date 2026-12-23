import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/exam.dart';
import '../models/part_index.dart';
import '../models/question_group.dart';
import 'content_cache.dart';

/// Reads `questionGroups` and resolves Storage download URLs.
class GroupRepository {
  GroupRepository(this._db, this._storage);

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  late final _contentCache = FirestoreContentCache(_db);

  final _urlCache = <String, String>{};

  Future<void> dispose() => _contentCache.dispose();

  /// Published group index for a part from `meta/partIndex_<part>`.
  ///
  /// This is the cheap practice-start path (DESIGN §16): one metadata read
  /// instead of scanning every published group in the part. Legacy databases
  /// which predate the index fall back to the old scan once.
  Future<PartIndex> publishedPartIndex(int part) async {
    final snap = await _contentCache.getDocument(
      _db.collection('meta').doc('partIndex_$part'),
      cacheKey: 'meta/partIndex_$part:v2',
    );
    if (snap.exists) return PartIndex.fromMeta(snap.data() ?? const {});
    final groups = await publishedGroups(part);
    return PartIndex.fromGroups(groups);
  }

  /// Published group ids for a part from `meta/partIndex_<part>`.
  Future<List<String>> publishedGroupIds(int part) async =>
      (await publishedPartIndex(part)).groupIds;

  /// All published groups for a part, ordered by id (deterministic).
  ///
  /// Prefer [publishedGroupIds] + [groupsByIds] on learner hot paths; this
  /// full scan is retained as a legacy/admin fallback.
  Future<List<QuestionGroup>> publishedGroups(int part) async {
    final snap = await _contentCache.getQuery(
      _db
          .collection('questionGroups')
          .where('part', isEqualTo: part)
          .where('status', isEqualTo: 'published'),
      cacheKey: 'publishedGroups:$part',
    );
    final groups = snap.docs.map(QuestionGroup.fromDoc).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return groups;
  }

  /// Published groups of one exam section, in real question order.
  Future<List<QuestionGroup>> publishedExamGroups(
    String testId,
    ExamSection section,
  ) async {
    final snap = await _contentCache.getQuery(
      _db
          .collection('questionGroups')
          .where('status', isEqualTo: 'published')
          .where('source.testId', isEqualTo: testId)
          .where('part', whereIn: section.parts),
      cacheKey: 'exam:$testId:${section.name}',
    );
    final groups = snap.docs.map(QuestionGroup.fromDoc).toList()
      ..sort(_compareExamGroups);
    return groups;
  }

  /// Same as [publishedExamGroups] but always reads the server, for building
  /// an offline pack that must contain the latest published content.
  Future<List<QuestionGroup>> publishedExamGroupsFromServer(
    String testId,
    ExamSection section,
  ) async {
    final snap = await _db
        .collection('questionGroups')
        .where('status', isEqualTo: 'published')
        .where('source.testId', isEqualTo: testId)
        .where('part', whereIn: section.parts)
        .get(const GetOptions(source: Source.server));
    final groups = snap.docs.map(QuestionGroup.fromDoc).toList()
      ..sort(_compareExamGroups);
    return groups;
  }

  /// Current published-content version from the server (null when offline).
  Future<int?> serverContentVersion() async {
    final snap = await _db
        .collection('meta')
        .doc('contentVersion')
        .get(const GetOptions(source: Source.server));
    if (!snap.exists) return 0;
    final value = snap.data()?['version'];
    return value is int ? value : int.tryParse('$value');
  }

  /// Current published-content version using the cache-first content cache.
  Future<int?> contentVersion() async {
    try {
      final snap = await _contentCache.getDocument(
        _db.collection('meta').doc('contentVersion'),
        cacheKey: 'meta/contentVersion',
      );
      if (!snap.exists) return 0;
      final value = snap.data()?['version'];
      return value is int ? value : int.tryParse('$value');
    } catch (_) {
      return null;
    }
  }

  /// Read the exam picker catalog from `meta/exams` (one document read).
  /// Legacy databases which predate the metadata document fall back to the
  /// old collection scan once.
  Future<List<ExamTestInfo>> examCatalog() async {
    final meta = await _contentCache.getDocument(
      _db.collection('meta').doc('exams'),
      cacheKey: 'meta/exams',
    );
    if (meta.exists) {
      return examCatalogFromMeta(meta.data() ?? const {});
    }
    final snap = await _contentCache.getQuery(
      _db
          .collection('questionGroups')
          .where('status', isEqualTo: 'published')
          .where('source.kind', isEqualTo: 'test'),
      cacheKey: 'legacyExamCatalog',
    );
    return buildExamCatalog(snap.docs.map(QuestionGroup.fromDoc));
  }

  static int _firstQuestionNo(QuestionGroup g) =>
      g.questions.fold(999, (best, q) => q.no < best ? q.no : best);

  static int _compareExamGroups(QuestionGroup a, QuestionGroup b) {
    final byQuestion = _firstQuestionNo(a).compareTo(_firstQuestionNo(b));
    return byQuestion != 0 ? byQuestion : a.id.compareTo(b.id);
  }

  /// Groups by id, in the given order (missing ids are dropped).
  Future<List<QuestionGroup>> groupsByIds(List<String> ids) async {
    final docs = await _contentCache.getDocumentsByIds(
      _db.collection('questionGroups'),
      ids,
    );
    final byId = {for (final doc in docs) doc.id: QuestionGroup.fromDoc(doc)};
    return [for (final id in ids) ?byId[id]];
  }

  /// Number of published groups per part (aggregation query, ~1 read each).
  Future<Map<int, int>> publishedCounts() async {
    final counts = await Future.wait([
      for (var part = 1; part <= 7; part++)
        _db
            .collection('questionGroups')
            .where('part', isEqualTo: part)
            .where('status', isEqualTo: 'published')
            .count()
            .get()
            .then((r) => r.count ?? 0),
    ]);
    return {for (var i = 0; i < 7; i++) i + 1: counts[i]};
  }

  /// Resolve URLs of a group's media ahead of time (fire and forget).
  void prefetch(QuestionGroup group) {
    for (final path in [?group.audioPath, ...group.imagePaths]) {
      downloadUrl(path).ignore();
    }
  }

  /// Download URL for a storage path (audio/... or images/...). Kept in memory
  /// and in SharedPreferences: objects are immutable, so the token stays valid
  /// and reopening the app does not need another Storage call.
  Future<String> downloadUrl(String storagePath) async {
    final cached = _urlCache[storagePath];
    if (cached != null) return cached;
    final prefs = await SharedPreferences.getInstance();
    final key = 'storageUrl:$storagePath';
    final url =
        prefs.getString(key) ??
        await _storage.ref(storagePath).getDownloadURL();
    _urlCache[storagePath] = url;
    if (prefs.getString(key) != url) await prefs.setString(key, url);
    return url;
  }
}
