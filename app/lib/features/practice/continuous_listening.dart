import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/models/question_group.dart';
import 'media_cache.dart';

final continuousAudioEngineProvider =
    Provider<ContinuousAudioEngine Function()>(
      (_) => JustAudioContinuousEngine.new,
    );

abstract class ContinuousAudioEngine {
  Stream<int?> get currentIndexStream;
  Stream<bool> get playingStream;
  Stream<bool> get completedStream;
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  bool get playing;

  Future<void> setFirstSource(
    String uri, {
    Duration initialPosition = Duration.zero,
  });
  Future<void> appendSource(String uri);
  Future<void> play();
  Future<void> pause();
  Future<void> dispose();
}

class JustAudioContinuousEngine implements ContinuousAudioEngine {
  final AudioPlayer _player = AudioPlayer();

  @override
  Stream<int?> get currentIndexStream => _player.currentIndexStream;

  @override
  Stream<bool> get playingStream => _player.playingStream;

  @override
  Stream<bool> get completedStream => _player.processingStateStream
      .map((state) => state == ProcessingState.completed)
      .distinct();

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration?> get durationStream => _player.durationStream;

  @override
  bool get playing => _player.playing;

  AudioSource _source(String uri) {
    final parsed = Uri.parse(uri);
    final remote = parsed.scheme == 'http' || parsed.scheme == 'https';
    return kIsWeb || !remote
        ? AudioSource.uri(parsed)
        // ignore: experimental_member_use
        : LockCachingAudioSource(parsed);
  }

  @override
  Future<void> setFirstSource(
    String uri, {
    Duration initialPosition = Duration.zero,
  }) async {
    await _player.setAudioSources(
      [_source(uri)],
      initialIndex: 0,
      initialPosition: initialPosition,
    );
  }

  @override
  Future<void> appendSource(String uri) => _player.addAudioSource(_source(uri));

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> dispose() => _player.dispose();
}

class ContinuousListeningController extends ChangeNotifier {
  ContinuousListeningController({
    required this.sessionId,
    required this.groups,
    required this.prepareAudio,
    required this.engine,
    this.startGroupIndex = 0,
    this.initialPosition = Duration.zero,
    this.initiallyCompleted = false,
    this.autoPlay = true,
    this.onProgress,
  }) : _playbackGroupIndex = startGroupIndex.clamp(
         0,
         groups.isEmpty ? 0 : groups.length - 1,
       ) {
    _position = initialPosition < Duration.zero
        ? Duration.zero
        : initialPosition;
  }

  final String sessionId;
  final List<QuestionGroup> groups;
  final Future<PreparedAudio> Function(String storagePath) prepareAudio;
  final ContinuousAudioEngine engine;
  final int startGroupIndex;
  final Duration initialPosition;
  final bool initiallyCompleted;
  final bool autoPlay;
  final void Function(int groupIndex, Duration position, bool completed)?
  onProgress;

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _disposed = false;
  bool _preparing = false;
  bool _ready = false;
  bool _playing = false;
  bool _autoplayBlocked = false;
  bool _completed = false;
  bool _appendDone = false;
  bool _waitingForAppend = false;
  int? _failedAt;
  int _playbackGroupIndex;
  Duration _position = Duration.zero;
  Duration? _duration;
  int _lastPersistedSec = -10;

  int get playbackGroupIndex => _playbackGroupIndex;
  QuestionGroup? get playbackGroup =>
      _playbackGroupIndex >= 0 && _playbackGroupIndex < groups.length
      ? groups[_playbackGroupIndex]
      : null;
  bool get preparing => _preparing;
  bool get ready => _ready;
  bool get playing => _playing;
  bool get autoplayBlocked => _autoplayBlocked;
  bool get completed => _completed;
  bool get hasError => _error != null;
  String? get error => _error;
  String? _error;
  Duration get position => _position;
  Duration? get duration => _duration;
  bool get canToggle => _ready && !_completed && _error == null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> start() async {
    if (_disposed || _ready) return;
    if (initiallyCompleted) {
      _ready = true;
      _completed = true;
      _notify();
      return;
    }
    _preparing = true;
    _error = null;
    _notify();
    try {
      final path = groups[startGroupIndex].audioPath;
      if (path == null) throw StateError('missing audio');
      final prepared = await prepareAudio(path);
      if (_disposed) return;
      await engine.setFirstSource(
        prepared.uri,
        initialPosition: initialPosition,
      );
      if (_disposed) return;
      _attachStreams();
      _ready = true;
      _preparing = false;
      _appendDone = startGroupIndex >= groups.length - 1;
      _notify();
      if (!_appendDone) unawaited(_appendRemaining(startGroupIndex + 1));
      if (autoPlay) unawaited(_play());
    } catch (_) {
      if (_disposed) return;
      _preparing = false;
      _error = 'Không tải được audio';
      _notify();
    }
  }

  void _attachStreams() {
    _subscriptions.add(engine.currentIndexStream.listen(_onIndex));
    _subscriptions.add(engine.playingStream.listen(_onPlaying));
    _subscriptions.add(engine.completedStream.listen(_onCompleted));
    _subscriptions.add(engine.positionStream.listen(_onPosition));
    _subscriptions.add(engine.durationStream.listen(_onDuration));
  }

  Future<void> _appendRemaining(int from) async {
    for (var i = from; i < groups.length; i++) {
      if (_disposed) return;
      final path = groups[i].audioPath;
      try {
        if (path == null) throw StateError('missing audio');
        final prepared = await prepareAudio(path);
        if (_disposed) return;
        await engine.appendSource(prepared.uri);
        if (_disposed) return;
        if (i >= groups.length - 1) _appendDone = true;
        if (_waitingForAppend) {
          _waitingForAppend = false;
          unawaited(_play());
        }
      } catch (_) {
        if (_disposed) return;
        _failedAt = i;
        _error = 'Không tải được audio bài ${i + 1}';
        _notify();
        unawaited(engine.pause());
        return;
      }
    }
  }

  Future<void> retry() async {
    if (_disposed) return;
    if (!_ready) {
      _error = null;
      await start();
      return;
    }
    final failed = _failedAt;
    if (failed == null) return;
    _failedAt = null;
    _error = null;
    _notify();
    unawaited(_appendRemaining(failed));
    unawaited(_play());
  }

  void _onIndex(int? relativeIndex) {
    if (relativeIndex == null) return;
    final absolute = startGroupIndex + relativeIndex;
    if (absolute < 0 || absolute >= groups.length) return;
    if (absolute == _playbackGroupIndex) return;
    _playbackGroupIndex = absolute;
    _position = Duration.zero;
    _duration = null;
    _completed = false;
    _notify();
    _persistProgress(force: true);
  }

  void _onPlaying(bool playing) {
    if (_playing == playing) return;
    _playing = playing;
    if (playing) _completed = false;
    _notify();
    if (!playing) _persistProgress(force: true);
  }

  void _onCompleted(bool completed) {
    if (!completed) return;
    if (!_appendDone && _error == null) {
      _waitingForAppend = true;
      return;
    }
    if (_completed) return;
    _completed = true;
    _playing = false;
    _notify();
    _persistProgress(force: true);
  }

  void _onPosition(Duration position) {
    _position = position;
    if (position.inSeconds - _lastPersistedSec >= 10) {
      _persistProgress(force: true);
    }
    _notify();
  }

  void _onDuration(Duration? duration) {
    if (_duration == duration) return;
    _duration = duration;
    _notify();
  }

  void _persistProgress({bool force = false}) {
    if (!force) return;
    _lastPersistedSec = _position.inSeconds;
    onProgress?.call(_playbackGroupIndex, _position, _completed);
  }

  Future<void> _play() async {
    if (_disposed || !_ready || _completed) return;
    _autoplayBlocked = false;
    _notify();
    try {
      await engine.play();
    } catch (_) {
      if (_disposed) return;
      _autoplayBlocked = true;
      _playing = false;
      _notify();
    }
  }

  Future<void> toggle() async {
    if (!canToggle) return;
    if (_playing) {
      await engine.pause();
    } else {
      unawaited(_play());
    }
  }

  Future<void> pause() async {
    if (!_ready || !_playing) return;
    await engine.pause();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _persistProgress(force: true);
    _disposed = true;
    for (final sub in _subscriptions) {
      unawaited(sub.cancel());
    }
    unawaited(engine.dispose());
    super.dispose();
  }
}
