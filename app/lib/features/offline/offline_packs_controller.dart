import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/exam.dart';
import '../../core/offline/offline_pack.dart';
import '../../core/offline/offline_providers.dart';

class OfflineDownloadState {
  const OfflineDownloadState.downloading({
    this.doneFiles = 0,
    this.totalFiles = 0,
    this.doneBytes = 0,
  }) : downloading = true,
       error = null;

  const OfflineDownloadState.failed(this.error)
    : downloading = false,
      doneFiles = 0,
      totalFiles = 0,
      doneBytes = 0;

  final bool downloading;
  final int doneFiles;
  final int totalFiles;
  final int doneBytes;
  final String? error;

  double get fraction => totalFiles == 0 ? 0 : doneFiles / totalFiles;
}

class OfflineDownloadsController
    extends Notifier<Map<String, OfflineDownloadState>> {
  final _cancelled = <String>{};

  @override
  Map<String, OfflineDownloadState> build() => const {};

  Future<void> download(OfflinePackKey key) async {
    final id = key.id;
    if (state[id]?.downloading == true) return;
    _cancelled.remove(id);
    state = {...state, id: const OfflineDownloadState.downloading()};
    try {
      await ref
          .read(offlinePackRepositoryProvider)
          .download(
            key,
            onProgress: (progress) {
              if (!(state[id]?.downloading ?? false)) return;
              state = {
                ...state,
                id: OfflineDownloadState.downloading(
                  doneFiles: progress.doneFiles,
                  totalFiles: progress.totalFiles,
                  doneBytes: progress.doneBytes,
                ),
              };
            },
            isCancelled: () => _cancelled.contains(id),
          );
      state = Map.of(state)..remove(id);
      _cancelled.remove(id);
    } on OfflineDownloadCancelled {
      state = Map.of(state)..remove(id);
      _cancelled.remove(id);
    } catch (error) {
      if (_cancelled.remove(id)) {
        state = Map.of(state)..remove(id);
      } else {
        state = {
          ...state,
          id: OfflineDownloadState.failed('$error'),
        };
      }
    }
  }

  void cancel(OfflinePackKey key) {
    if (state[key.id]?.downloading == true) {
      _cancelled.add(key.id);
    }
  }

  void clearError(OfflinePackKey key) {
    if (state[key.id]?.error != null) {
      state = Map.of(state)..remove(key.id);
    }
  }

  Future<void> downloadAll(String testId) async {
    for (final section in ExamSection.values) {
      final key = OfflinePackKey(testId, section);
      if (ref.read(offlinePackRepositoryProvider).packFor(key) != null) {
        continue;
      }
      await download(key);
      if (_cancelled.contains(key.id) || state[key.id]?.error != null) break;
    }
  }

  Future<void> delete(OfflinePackKey key) async {
    if (state[key.id]?.downloading == true) cancel(key);
    await ref.read(offlinePackRepositoryProvider).delete(key);
  }
}

final offlineDownloadsControllerProvider =
    NotifierProvider<OfflineDownloadsController, Map<String, OfflineDownloadState>>(
      OfflineDownloadsController.new,
    );
