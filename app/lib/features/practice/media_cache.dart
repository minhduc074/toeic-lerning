import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/firebase/providers.dart';
import '../../core/models/question_group.dart';
import '../../core/offline/offline_pack_repository.dart';
import '../../core/offline/offline_providers.dart';
import 'audio_media_store.dart';
import 'audio_media_store_factory.dart';

/// Session media cache shared by practice screens. Audio is stored by the
/// platform implementation (Blob URL on web, cache file on native); images
/// are kept as bytes in memory and, on native, persisted by the same store.
/// Downloaded offline packs are checked first so offline practice needs no
/// network; otherwise Storage objects are immutable, so entries are keyed by
/// Storage path and never revalidated.
final practiceMediaCacheProvider = Provider<PracticeMediaCache>((ref) {
  final repository = ref.watch(groupRepositoryProvider);
  final offline = ref.watch(offlinePackRepositoryProvider);
  final cache = PracticeMediaCache(
    resolveUrl: repository.downloadUrl,
    offline: offline,
  );
  ref.onDispose(cache.dispose);
  return cache;
});

class PreparedAudio {
  const PreparedAudio(this.uri, {required this.cached});

  final String uri;
  final bool cached;
}

class PreparedImage {
  const PreparedImage.bytes(this.bytes) : remoteUrl = null;
  const PreparedImage.remote(this.remoteUrl) : bytes = null;

  final Uint8List? bytes;
  final String? remoteUrl;
}

enum _MediaKind { audio, image }

class _MediaJob {
  _MediaJob({required this.path, required this.kind, required this.priority});

  final String path;
  final _MediaKind kind;
  final completer = Completer<Object>();
  int priority;

  String get key => '${kind.name}:$path';
}

/// Priority-aware media downloader. The current group wins, then upcoming
/// groups in session order; previous groups and stale jobs are deprioritized.
class PracticeMediaCache {
  PracticeMediaCache({
    required Future<String> Function(String storagePath) resolveUrl,
    http.Client? client,
    AudioMediaStore? audioStore,
    OfflinePackRepository? offline,
    int maxConcurrent = 3,
  }) : _resolveUrl = resolveUrl,
       _client = client ?? http.Client(),
       _ownsClient = client == null,
       _audioStore = audioStore ?? createAudioMediaStore(),
       _offline = offline,
       _maxConcurrent = maxConcurrent;

  final Future<String> Function(String storagePath) _resolveUrl;
  final http.Client _client;
  final bool _ownsClient;
  final AudioMediaStore _audioStore;
  final OfflinePackRepository? _offline;
  final int _maxConcurrent;

  final _audioReady = <String, PreparedAudio>{};
  final _imageReady = <String, PreparedImage>{};
  final _jobs = <String, _MediaJob>{};
  final _waiting = <_MediaJob>[];
  int _running = 0;
  bool _batching = false;

  static const _previousGroupPenalty = 10000;
  static const _staleSessionPenalty = 20000;

  /// Queue every media file in [groups]. Safe to call repeatedly; existing
  /// jobs are deduplicated and waiting jobs receive the newest priority.
  void preloadGroups(
    List<QuestionGroup> groups, {
    required int currentIndex,
    bool includeAudio = true,
  }) {
    final activeKeys = <String>{};
    _batching = true;
    for (final (index, group) in groups.indexed) {
      final base = _priorityFor(index, currentIndex) * 2;
      final audio = group.audioPath;
      if (audio != null && includeAudio) {
        activeKeys.add(_jobKey(_MediaKind.audio, audio));
      }
      for (final image in group.imagePaths) {
        activeKeys.add(_jobKey(_MediaKind.image, image));
      }

      if (audio != null && includeAudio) {
        _enqueue(audio, _MediaKind.audio, base, syncPriority: true);
      }
      for (final image in group.imagePaths) {
        _enqueue(image, _MediaKind.image, base + 1, syncPriority: true);
      }
    }
    _batching = false;

    // If the learner abandoned a session mid-preload, waiting jobs from that
    // session must not starve the new current group. Running jobs are small
    // and are allowed to finish.
    for (final job in _waiting) {
      if (!activeKeys.contains(job.key) &&
          job.priority < _staleSessionPenalty) {
        job.priority += _staleSessionPenalty;
      }
    }
    _pump();
  }

  Future<PreparedAudio> prepareAudio(
    String storagePath, {
    int priority = 0,
  }) async {
    final ready = _audioReady[storagePath];
    if (ready != null) return ready;
    final job = _enqueue(storagePath, _MediaKind.audio, priority);
    if (job == null) {
      final cached = _audioReady[storagePath];
      if (cached != null) return cached;
      throw StateError('Audio job was not queued: $storagePath');
    }
    final result = await job.completer.future;
    return result as PreparedAudio;
  }

  Future<PreparedImage> prepareImage(
    String storagePath, {
    int priority = 0,
  }) async {
    final ready = _imageReady[storagePath];
    if (ready != null) return ready;
    final job = _enqueue(storagePath, _MediaKind.image, priority);
    if (job == null) {
      final cached = _imageReady[storagePath];
      if (cached != null) return cached;
      throw StateError('Image job was not queued: $storagePath');
    }
    final result = await job.completer.future;
    return result as PreparedImage;
  }

  static int _priorityFor(int index, int currentIndex) {
    if (index < currentIndex) return _previousGroupPenalty + index;
    return index - currentIndex;
  }

  static String _jobKey(_MediaKind kind, String path) => '${kind.name}:$path';

  bool _isReady(_MediaKind kind, String path) => kind == _MediaKind.audio
      ? _audioReady.containsKey(path)
      : _imageReady.containsKey(path);

  _MediaJob? _enqueue(
    String path,
    _MediaKind kind,
    int priority, {
    bool syncPriority = false,
  }) {
    if (_isReady(kind, path)) return null;
    final key = _jobKey(kind, path);
    final existing = _jobs[key];
    if (existing != null) {
      if (syncPriority || priority < existing.priority) {
        existing.priority = priority;
      }
      if (!_batching) _pump();
      return existing;
    }

    final job = _MediaJob(path: path, kind: kind, priority: priority);
    _jobs[key] = job;
    _waiting.add(job);
    // Background preloads may not have a UI listener yet. This error handler
    // only suppresses unhandled-async-error noise; callers can still await
    // the same future and receive the error normally.
    job.completer.future.then((_) {}, onError: (_) {});
    if (!_batching) _pump();
    return job;
  }

  void _pump() {
    _waiting.sort((a, b) {
      final byPriority = a.priority.compareTo(b.priority);
      if (byPriority != 0) return byPriority;
      if (a.kind != b.kind) return a.kind == _MediaKind.audio ? -1 : 1;
      return a.path.compareTo(b.path);
    });
    while (_running < _maxConcurrent && _waiting.isNotEmpty) {
      final job = _waiting.removeAt(0);
      _running++;
      unawaited(_run(job));
    }
  }

  Future<void> _run(_MediaJob job) async {
    try {
      final result = await _download(job);
      if (job.kind == _MediaKind.audio) {
        _audioReady[job.path] = result as PreparedAudio;
      } else {
        _imageReady[job.path] = result as PreparedImage;
      }
      job.completer.complete(result);
    } catch (error, stackTrace) {
      if (!job.completer.isCompleted) {
        job.completer.completeError(error, stackTrace);
      }
    } finally {
      _running--;
      _jobs.remove(job.key);
      _pump();
    }
  }

  Future<Object> _download(_MediaJob job) async {
    final offline = _offline;
    if (offline != null) {
      try {
        if (job.kind == _MediaKind.audio) {
          final uri = await offline.mediaUri(job.path);
          if (uri != null) return PreparedAudio(uri, cached: true);
        } else {
          final bytes = await offline.mediaBytes(job.path);
          if (bytes != null) return PreparedImage.bytes(bytes);
        }
      } catch (_) {
        // Corrupt/missing pack entry: fall back to the remote object.
      }
    }
    final remoteUrl = await _resolveUrl(job.path);
    return job.kind == _MediaKind.audio
        ? _downloadAudio(job.path, remoteUrl)
        : _downloadImage(job.path, remoteUrl);
  }

  /// Drops per-session media so a new session (or a deleted pack) does not
  /// keep decrypted audio/images or Blob URLs alive.
  void clearMemory() {
    _audioReady.clear();
    _imageReady.clear();
    _offline?.releaseMediaCache();
  }

  static String _storeKey(String path, String ext) =>
      '${sha256.convert(utf8.encode(path))}.$ext';

  Future<PreparedAudio> _downloadAudio(String path, String remoteUrl) async {
    final key = _storeKey(path, 'mp3');
    try {
      final cached = await _audioStore.get(key);
      if (cached != null) return PreparedAudio(cached, cached: true);

      final bytes = await _getBytes(remoteUrl);
      final uri = await _audioStore.put(key, bytes, 'audio/mpeg');
      return PreparedAudio(uri, cached: true);
    } catch (_) {
      // HTML media elements and native players may still be able to stream a
      // cross-origin media URL even when a byte preload failed, so playback
      // falls back to the remote object instead of failing the question.
      return PreparedAudio(remoteUrl, cached: false);
    }
  }

  Future<PreparedImage> _downloadImage(String path, String remoteUrl) async {
    final key = _storeKey(path, 'img');
    try {
      final cached = await _audioStore.getBytes(key);
      if (cached != null) return PreparedImage.bytes(cached);

      final bytes = await _getBytes(remoteUrl);
      await _audioStore.putBytes(key, bytes).catchError((_) {});
      return PreparedImage.bytes(bytes);
    } catch (_) {
      return PreparedImage.remote(remoteUrl);
    }
  }

  Future<Uint8List> _getBytes(String url) async {
    final response = await _client.get(Uri.parse(url));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('HTTP ${response.statusCode} for $url');
    }
    if (response.bodyBytes.isEmpty) {
      throw StateError('Empty media response for $url');
    }
    return response.bodyBytes;
  }

  void dispose() {
    clearMemory();
    if (_ownsClient) _client.close();
  }
}
