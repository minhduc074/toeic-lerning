import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../firebase/group_repository.dart';
import '../models/exam.dart';
import '../models/part_index.dart';
import '../models/question_group.dart';
import 'offline_pack.dart';
import 'offline_pack_store.dart';

/// Network source used to build an offline pack. Kept as an interface so the
/// download pipeline can be unit-tested without Firebase.
abstract interface class OfflinePackSource {
  Future<int?> currentContentVersion();

  Future<List<QuestionGroup>> examGroups(String testId, ExamSection section);

  Future<String> mediaUrl(String storagePath);
}

class GroupRepositoryOfflineSource implements OfflinePackSource {
  const GroupRepositoryOfflineSource(this._repository);

  final GroupRepository _repository;

  @override
  Future<int?> currentContentVersion() => _repository.serverContentVersion();

  @override
  Future<List<QuestionGroup>> examGroups(String testId, ExamSection section) =>
      _repository.publishedExamGroupsFromServer(testId, section);

  @override
  Future<String> mediaUrl(String storagePath) =>
      _repository.downloadUrl(storagePath);
}

class OfflineDownloadProgress {
  const OfflineDownloadProgress({
    required this.doneFiles,
    required this.totalFiles,
    required this.doneBytes,
  });

  final int doneFiles;
  final int totalFiles;
  final int doneBytes;

  double get fraction => totalFiles == 0 ? 0 : doneFiles / totalFiles;
}

/// In-memory registry of installed offline packs + downloader + media lookup.
class OfflinePackRepository {
  OfflinePackRepository({
    required OfflinePackStore store,
    OfflinePackSource? source,
    http.Client? client,
    int concurrency = 3,
  }) : _store = store,
       _source = source,
       _client = client ?? http.Client(),
       _ownsClient = client == null,
       _concurrency = concurrency;

  final OfflinePackStore _store;
  final OfflinePackSource? _source;
  final http.Client _client;
  final bool _ownsClient;
  final int _concurrency;

  final _packs = <String, OfflinePackData>{};
  final _groupOwner = <String, String>{};
  final _mediaOwner = <String, String>{};
  final _changes = StreamController<void>.broadcast();
  bool _initialized = false;

  Stream<void> get changes => _changes.stream;

  bool get initialized => _initialized;

  List<OfflinePackData> get installedPacks {
    final packs = _packs.values.toList()
      ..sort((a, b) {
        final byTest = a.meta.testId.compareTo(b.meta.testId);
        return byTest != 0
            ? byTest
            : a.meta.section.index.compareTo(b.meta.section.index);
      });
    return packs;
  }

  OfflinePackData? packFor(OfflinePackKey key) => _packs[key.id];

  OfflinePackData? packForTestSection(String testId, ExamSection section) =>
      _packs[OfflinePackKey(testId, section).id];

  OfflinePackData? packContainingGroup(String groupId) {
    final owner = _groupOwner[groupId];
    return owner == null ? null : _packs[owner];
  }

  List<QuestionGroup> allGroups() => [
    for (final pack in _packs.values) ...pack.groups,
  ];

  List<String> groupIdsForPart(int part) => [
    for (final pack in _packs.values)
      for (final group in pack.groups)
        if (group.part == part) group.id,
  ];

  List<String> scopedGroupIdsForPart(int part, Set<String> testIds) {
    if (testIds.isEmpty) return groupIdsForPart(part);
    return [
      for (final pack in _packs.values)
        for (final group in pack.groups)
          if (group.part == part &&
              group.source?.kind == SourceKind.test &&
              testIds.contains(group.source?.testId?.trim()))
            group.id,
    ]..sort();
  }

  PartIndex partIndexForPart(int part) => PartIndex.fromGroups([
    for (final pack in _packs.values)
      for (final group in pack.groups)
        if (group.part == part) group,
  ]);

  List<QuestionGroup> groupsByIds(List<String> ids) {
    final byId = <String, QuestionGroup>{
      for (final pack in _packs.values)
        for (final group in pack.groups) group.id: group,
    };
    return [
      for (final id in ids)
        if (byId[id] case final group?) group,
    ];
  }

  Future<Uint8List?> mediaBytes(String storagePath) =>
      _store.readMediaBytes(storagePath);

  Future<String?> mediaUri(String storagePath) => _store.mediaUri(storagePath);

  void releaseMediaCache() => _store.releaseMediaCache();

  int get totalBytes =>
      _packs.values.fold(0, (sum, pack) => sum + pack.meta.sizeBytes);

  Future<int?> currentContentVersion() async {
    final source = _source;
    if (source == null) return null;
    try {
      return await source.currentContentVersion();
    } catch (_) {
      return null;
    }
  }

  Future<void> init() async {
    final packs = await _store.init();
    _packs.clear();
    _groupOwner.clear();
    _mediaOwner.clear();
    for (final pack in packs) {
      _indexPack(pack);
    }
    _initialized = true;
    _notify();
  }

  void _indexPack(OfflinePackData pack) {
    _packs[pack.key.id] = pack;
    for (final group in pack.groups) {
      _groupOwner[group.id] = pack.key.id;
    }
    for (final ref in pack.media) {
      _mediaOwner[ref.path] = pack.key.id;
    }
  }

  void _unindexPack(String keyId) {
    _packs.remove(keyId);
    _groupOwner.removeWhere((_, owner) => owner == keyId);
    _mediaOwner.removeWhere((_, owner) => owner == keyId);
  }

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Downloads one exam section and stores it atomically. Throws
  /// [OfflineDownloadCancelled] when [isCancelled] turns true.
  Future<OfflinePackData> download(
    OfflinePackKey key, {
    void Function(OfflineDownloadProgress progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final source = _source;
    if (source == null) {
      throw const OfflinePackException('Chưa cấu hình nguồn tải đề.');
    }

    final int? version;
    final List<QuestionGroup> groups;
    try {
      version = await source.currentContentVersion();
      groups = await source.examGroups(key.testId, key.section);
    } catch (error) {
      if (error is OfflinePackException) rethrow;
      throw const OfflinePackException(
        'Không tải được đề. Kiểm tra kết nối mạng và thử lại.',
      );
    }
    if (groups.isEmpty) {
      throw OfflinePackException(
        'Đề ${examTestShortLabel(key.testId)} ${key.section.label} chưa có dữ liệu.',
      );
    }

    final paths = <String>[];
    final seenPaths = <String>{};
    for (final group in groups) {
      for (final path in [?group.audioPath, ...group.imagePaths]) {
        if (seenPaths.add(path)) paths.add(path);
      }
    }

    final writer = await _store.beginWrite(key);
    var writeLock = Future<void>.value();
    Future<void> addMedia(String path, Uint8List bytes) {
      final result = writeLock.then((_) => writer.addMedia(path, bytes));
      writeLock = result.catchError((_) {});
      return result;
    }

    var doneFiles = 0;
    var doneBytes = 0;
    var nextIndex = 0;
    Object? firstError;
    var cancelled = false;
    final totalFiles = paths.length;
    onProgress?.call(
      OfflineDownloadProgress(
        doneFiles: 0,
        totalFiles: totalFiles,
        doneBytes: 0,
      ),
    );

    Future<void> worker() async {
      while (true) {
        if (cancelled || firstError != null) return;
        if (isCancelled?.call() == true) {
          cancelled = true;
          return;
        }
        final index = nextIndex++;
        if (index >= paths.length) return;
        final path = paths[index];
        try {
          final url = await source.mediaUrl(path);
          final bytes = await _getBytes(url, isCancelled);
          if (isCancelled?.call() == true) {
            cancelled = true;
            return;
          }
          await addMedia(path, bytes);
          doneFiles++;
          doneBytes += bytes.length;
          onProgress?.call(
            OfflineDownloadProgress(
              doneFiles: doneFiles,
              totalFiles: totalFiles,
              doneBytes: doneBytes,
            ),
          );
        } catch (error) {
          firstError ??= error is OfflinePackException
              ? error
              : const OfflinePackException(
                  'Không tải được dữ liệu đề. Kiểm tra kết nối mạng và thử lại.',
                );
          return;
        }
      }
    }

    try {
      final workers = min(_concurrency, max(1, totalFiles));
      await Future.wait([for (var i = 0; i < workers; i++) worker()]);
      await writeLock;
      if (cancelled || isCancelled?.call() == true) {
        await writer.abort();
        throw const OfflineDownloadCancelled();
      }
      if (firstError != null) {
        await writer.abort();
        throw firstError!;
      }

      final questionNos = <int>{
        for (final group in groups)
          for (final question in group.questions) question.no,
      };
      final media = writer.media;
      final meta = OfflinePackMeta(
        testId: key.testId,
        section: key.section,
        contentVersion: version ?? 0,
        downloadedAt: DateTime.now(),
        sizeBytes: media.fold(0, (sum, ref) => sum + ref.size),
        groupCount: groups.length,
        questionCount: questionNos.length,
      );
      final data = OfflinePackData(meta: meta, groups: groups, media: media);
      await writer.commit(data);
      _unindexPack(key.id);
      _indexPack(data);
      _notify();
      onProgress?.call(
        OfflineDownloadProgress(
          doneFiles: totalFiles,
          totalFiles: totalFiles,
          doneBytes: doneBytes,
        ),
      );
      return data;
    } catch (_) {
      try {
        await writer.abort();
      } catch (_) {}
      rethrow;
    }
  }

  Future<Uint8List> _getBytes(String url, bool Function()? isCancelled) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      if (isCancelled?.call() == true) {
        throw const OfflineDownloadCancelled();
      }
      final response = await _client.get(Uri.parse(url));
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          response.bodyBytes.isNotEmpty) {
        return response.bodyBytes;
      }
      if (attempt == 1) {
        throw OfflinePackException(
          'Không tải được file (HTTP ${response.statusCode}).',
        );
      }
    }
    throw const OfflinePackException('Không tải được file.');
  }

  Future<void> delete(OfflinePackKey key) async {
    await _store.deletePack(key);
    _unindexPack(key.id);
    _notify();
  }

  void dispose() {
    _changes.close();
    if (_ownsClient) _client.close();
  }
}
