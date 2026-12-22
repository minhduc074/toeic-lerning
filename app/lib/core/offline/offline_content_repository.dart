import '../firebase/group_repository.dart';
import '../models/exam.dart';
import '../models/question_group.dart';
import 'offline_pack.dart';
import 'offline_pack_repository.dart';

class OfflineUnavailableException implements Exception {
  const OfflineUnavailableException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Learner content source: Firestore when online (with the existing
/// cache-first path), downloaded packs when offline or when the network call
/// fails.
class ContentRepository {
  ContentRepository({
    required GroupRepository groups,
    required OfflinePackRepository packs,
    required Future<bool> Function() isOnline,
  }) : _groups = groups,
       _packs = packs,
       _isOnline = isOnline;

  final GroupRepository _groups;
  final OfflinePackRepository _packs;
  final Future<bool> Function() _isOnline;

  Future<bool> get isOnline => _isOnline();

  Future<List<ExamTestInfo>> examCatalog() async {
    if (await _isOnline()) {
      try {
        return await _groups.examCatalog();
      } catch (_) {
        // Fall back to downloaded packs below.
      }
    }
    return buildExamCatalog(_packs.allGroups());
  }

  Future<List<QuestionGroup>> publishedExamGroups(
    String testId,
    ExamSection section,
  ) async {
    final key = OfflinePackKey(testId, section);
    if (await _isOnline()) {
      try {
        return await _groups.publishedExamGroups(testId, section);
      } catch (_) {
        final pack = _packs.packFor(key);
        if (pack != null) return List.of(pack.groups);
        rethrow;
      }
    }
    final pack = _packs.packFor(key);
    if (pack == null) {
      throw OfflineUnavailableException(
        'Đề ${examTestShortLabel(testId)} ${section.label} chưa tải về máy. '
        'Hãy kết nối mạng và tải đề trong "Đề tải về".',
      );
    }
    return List.of(pack.groups);
  }

  Future<List<String>> publishedGroupIds(int part) async {
    if (await _isOnline()) {
      try {
        return await _groups.publishedGroupIds(part);
      } catch (_) {
        // Fall back to downloaded packs below.
      }
    }
    return _packs.groupIdsForPart(part);
  }

  Future<List<QuestionGroup>> groupsByIds(List<String> ids) async {
    if (await _isOnline()) {
      try {
        return await _groups.groupsByIds(ids);
      } catch (_) {
        // Fall back to downloaded packs below.
      }
    }
    return _packs.groupsByIds(ids);
  }

  Future<String> downloadUrl(String storagePath) =>
      _groups.downloadUrl(storagePath);

  Future<int?> currentContentVersion() => _packs.currentContentVersion();
}
