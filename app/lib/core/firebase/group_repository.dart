import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/exam.dart';
import '../models/question_group.dart';

/// Reads `questionGroups` and resolves Storage download URLs.
class GroupRepository {
  GroupRepository(this._db, this._storage);

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  final _urlCache = <String, String>{};

  /// Published group ids for a part from `meta/partIndex_<part>`.
  ///
  /// This is the cheap practice-start path (DESIGN §16): one metadata read
  /// instead of scanning every published group in the part. Legacy databases
  /// which predate the index fall back to the old scan once.
  Future<List<String>> publishedGroupIds(int part) async {
    final snap = await _db.collection('meta').doc('partIndex_$part').get();
    if (snap.exists) {
      final raw = snap.data()?['groupIds'];
      return [
        if (raw is List)
          for (final id in raw)
            if (id is String) id,
      ];
    }
    final groups = await publishedGroups(part);
    return [for (final g in groups) g.id];
  }

  /// All published groups for a part, ordered by id (deterministic).
  ///
  /// Prefer [publishedGroupIds] + [groupsByIds] on learner hot paths; this
  /// full scan is retained as a legacy/admin fallback.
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

  /// Published groups of one exam section, in real question order.
  Future<List<QuestionGroup>> publishedExamGroups(
    String testId,
    ExamSection section,
  ) async {
    final snap = await _db
        .collection('questionGroups')
        .where('status', isEqualTo: 'published')
        .where('source.testId', isEqualTo: testId)
        .where('part', whereIn: section.parts)
        .get();
    final groups = snap.docs.map(QuestionGroup.fromDoc).toList()
      ..sort(_compareExamGroups);
    return groups;
  }

  /// Read the exam picker catalog from `meta/exams` (one document read).
  /// Legacy databases which predate the metadata document fall back to the
  /// old collection scan once.
  Future<List<ExamTestInfo>> examCatalog() async {
    final meta = await _db.collection('meta').doc('exams').get();
    if (meta.exists) {
      return examCatalogFromMeta(meta.data() ?? const {});
    }
    final snap = await _db
        .collection('questionGroups')
        .where('status', isEqualTo: 'published')
        .where('source.kind', isEqualTo: 'test')
        .get();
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
    final byId = <String, QuestionGroup>{};
    for (var i = 0; i < ids.length; i += 30) {
      final chunk = ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30);
      final snap = await _db
          .collection('questionGroups')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (final d in snap.docs) {
        byId[d.id] = QuestionGroup.fromDoc(d);
      }
    }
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

  /// Download URL for a storage path (audio/... or images/...), cached.
  Future<String> downloadUrl(String storagePath) async {
    final cached = _urlCache[storagePath];
    if (cached != null) return cached;
    final url = await _storage.ref(storagePath).getDownloadURL();
    _urlCache[storagePath] = url;
    return url;
  }
}
