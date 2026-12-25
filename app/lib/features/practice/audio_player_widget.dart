import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/theme/app_theme.dart';

/// Player of the clip currently on screen, for keyboard shortcuts
/// (Space play/pause, ←/→ seek). Null when no clip is mounted.
final activeAudio = ValueNotifier<AudioControls?>(null);

/// Owner (widget state) of the clip still loading, null once it is playable.
/// The practice clock stops counting while this is set.
final audioPending = ValueNotifier<Object?>(null);

/// What keyboard shortcuts may do with the on-screen player.
class AudioControls {
  AudioControls(this._player, this.canSeek);

  final AudioPlayer _player;
  final bool canSeek;
  bool blocked = false; // one-play limit reached

  void toggle() {
    if (_player.playing) {
      _player.pause();
    } else if (!blocked) {
      _player.play();
    }
  }

  void seekBy(Duration delta) {
    if (!canSeek) return;
    final dur = _player.duration ?? Duration.zero;
    var to = _player.position + delta;
    if (to < Duration.zero) to = Duration.zero;
    if (to > dur) to = dur;
    _player.seek(to);
  }
}

/// Audio player bar for one clip. In test mode ([limitOnePlay]) the play
/// button is disabled after the first full playback and the seek bar hidden.
class AudioPlayerWidget extends ConsumerStatefulWidget {
  const AudioPlayerWidget({
    super.key,
    required this.url,
    this.limitOnePlay = false,
    this.autoPlay = false,
    this.deferLoad = false,
    this.compact = false,
    this.onCompleted,
  });

  final String url;
  final bool limitOnePlay;
  final bool autoPlay;

  /// Do not open the media URL until the learner presses Play. Used by admin
  /// review lists where rows must stay cheap until explicitly played.
  final bool deferLoad;

  /// Slim single-row player for the practice screen: smaller controls, thin
  /// progress bar and inline time labels.
  final bool compact;
  final VoidCallback? onCompleted;

  @override
  ConsumerState<AudioPlayerWidget> createState() => _AudioPlayerWidgetState();
}

class _AudioPlayerWidgetState extends ConsumerState<AudioPlayerWidget> {
  late final AudioPlayer _player;
  late final AudioControls _controls;
  bool _loading = true;
  String? _error;
  bool _completedOnce = false;
  bool _autoPlayFailed = false;
  bool _sourceLoaded = false;
  double _speed = 1.0;
  bool _speedTouched = false;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _controls = AudioControls(_player, !widget.limitOnePlay);
    _speed = ref.read(appUserProvider).value?.settings.playbackSpeed ?? 1.0;
    unawaited(_player.setSpeed(_speed));
    if (!widget.deferLoad) {
      activeAudio.value = _controls;
      audioPending.value = this;
      unawaited(_init());
    } else {
      _loading = false;
    }
  }

  Future<void> _init({bool playAfterLoad = false}) async {
    try {
      // Preloaded clips arrive as blob: (web) or file: (native) URIs and can
      // be played directly. Remote fallback URLs still use just_audio's disk
      // cache on Android.
      final uri = Uri.parse(widget.url);
      final remote = uri.scheme == 'http' || uri.scheme == 'https';
      await _player.setAudioSource(
        // ignore: experimental_member_use
        kIsWeb || !remote ? AudioSource.uri(uri) : LockCachingAudioSource(uri),
      );
      _player.processingStateStream.listen((state) {
        if (state == ProcessingState.completed && mounted) {
          setState(() => _completedOnce = true);
          _controls.blocked = widget.limitOnePlay;
          _player.pause();
          _player.seek(Duration.zero);
          widget.onCompleted?.call();
        }
      });
      if (audioPending.value == this) audioPending.value = null;
      if (mounted) {
        setState(() {
          _loading = false;
          _sourceLoaded = true;
        });
        if (widget.autoPlay || playAfterLoad) unawaited(_tryAutoPlay());
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Không tải được audio';
        });
      }
    }
  }

  void _togglePlayback() {
    if (widget.deferLoad && !_sourceLoaded) {
      setState(() => _loading = true);
      unawaited(_init(playAfterLoad: true));
      return;
    }
    _controls.toggle();
  }

  Future<void> _tryAutoPlay() async {
    try {
      await _player.play();
    } catch (_) {
      // Browsers may reject autoplay outside a user-gesture call stack. The
      // normal play button remains available as the explicit fallback.
      if (mounted) setState(() => _autoPlayFailed = true);
    }
  }

  @override
  void dispose() {
    if (activeAudio.value == _controls) activeAudio.value = null;
    if (audioPending.value == this) audioPending.value = null;
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _syncDefaultSpeed() {
    if (_speedTouched) return;
    final speed = ref.watch(appUserProvider).value?.settings.playbackSpeed;
    if (speed != null && speed != _speed) {
      _speed = speed;
      unawaited(_player.setSpeed(speed));
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncDefaultSpeed();
    if (_error != null) {
      return Row(
        children: [
          const Icon(Icons.error_outline),
          const SizedBox(width: 8),
          Text(_error!),
        ],
      );
    }
    final blockPlay = widget.limitOnePlay && _completedOnce;
    final text = Theme.of(context).textTheme;
    if (widget.compact) {
      return _buildCompact(context, blockPlay, text);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            StreamBuilder<bool>(
              stream: _player.playingStream,
              builder: (_, snap) {
                final playing = snap.data ?? false;
                return IconButton.filled(
                  visualDensity: VisualDensity.compact,
                  tooltip: _playTooltip(playing),
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                  onPressed: blockPlay && !playing ? null : _togglePlayback,
                );
              },
            ),
          const SizedBox(width: 8),
          Expanded(
            child: widget.limitOnePlay
                ? Text(
                    _completedOnce
                        ? 'Đã nghe xong'
                        : 'Nghe 1 lần — tập trung nhé',
                    style: text.bodySmall,
                  )
                : StreamBuilder<Duration>(
                    stream: _player.positionStream,
                    builder: (_, snap) {
                      final pos = snap.data ?? Duration.zero;
                      final dur = _player.duration ?? Duration.zero;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 28,
                            child: Slider(
                              value: dur.inMilliseconds == 0
                                  ? 0
                                  : (pos.inMilliseconds / dur.inMilliseconds)
                                        .clamp(0, 1),
                              onChanged: (v) => _player.seek(
                                Duration(
                                  milliseconds: (v * dur.inMilliseconds)
                                      .round(),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_fmt(pos), style: text.labelSmall),
                              Text(_fmt(dur), style: text.labelSmall),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
          ),
          if (!widget.limitOnePlay) _speedMenu(text.labelLarge),
        ],
      ),
    );
  }

  String _playTooltip(bool playing) => playing
      ? 'Tạm dừng (Space)'
      : _autoPlayFailed
      ? 'Trình duyệt chặn tự phát — nhấn để phát'
      : 'Phát (Space)';

  Widget _speedMenu(TextStyle? style) => PopupMenuButton<double>(
    tooltip: 'Tốc độ',
    icon: Text('${_speed}x', style: style),
    onSelected: (v) {
      _speedTouched = true;
      setState(() => _speed = v);
      _player.setSpeed(v);
    },
    itemBuilder: (_) => [
      for (final s in [0.75, 1.0, 1.25, 1.5])
        PopupMenuItem(value: s, child: Text('${s}x')),
    ],
  );

  Widget _buildCompact(BuildContext context, bool blockPlay, TextTheme text) {
    final tokens = context.tokens;
    final playButton = _loading
        ? Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.primarySoft,
              shape: BoxShape.circle,
            ),
            child: SizedBox(
              width: 19,
              height: 19,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.primaryStrong,
              ),
            ),
          )
        : StreamBuilder<bool>(
            stream: _player.playingStream,
            builder: (_, snap) {
              final playing = snap.data ?? false;
              final enabled = !(blockPlay && !playing);
              return Tooltip(
                message: _playTooltip(playing),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: enabled ? _togglePlayback : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: enabled ? tokens.brandMarkGradient : null,
                      color: enabled ? null : tokens.surface2,
                      shape: BoxShape.circle,
                      boxShadow: enabled
                          ? [
                              BoxShadow(
                                color: tokens.primary.withValues(alpha: 0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 23,
                      color: enabled ? tokens.onAccent : tokens.text3,
                    ),
                  ),
                ),
              );
            },
          );
    final speed = widget.limitOnePlay
        ? null
        : PopupMenuButton<double>(
            tooltip: 'Tốc độ',
            padding: EdgeInsets.zero,
            position: PopupMenuPosition.under,
            onSelected: (v) {
              _speedTouched = true;
              setState(() => _speed = v);
              _player.setSpeed(v);
            },
            itemBuilder: (_) => [
              for (final speed in [0.75, 1.0, 1.25, 1.5])
                PopupMenuItem(value: speed, child: Text('${speed}x')),
            ],
            child: Container(
              width: 38,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tokens.surface2,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: tokens.border),
              ),
              child: Text(
                '${_speed}x',
                style: text.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: tokens.primaryStrong,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          );
    return Container(
      height: 54,
      padding: const EdgeInsets.fromLTRB(7, 6, 7, 6),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: tokens.border),
        boxShadow: [
          BoxShadow(
            color: tokens.text.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          playButton,
          const SizedBox(width: 8),
          Expanded(
            child: widget.limitOnePlay
                ? Row(
                    children: [
                      Icon(
                        Icons.headphones_rounded,
                        size: 17,
                        color: tokens.primaryStrong,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _completedOnce
                              ? 'Đã nghe xong'
                              : 'Nghe 1 lần — tập trung nhé',
                          style: text.labelMedium?.copyWith(
                            color: tokens.text2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  )
                : StreamBuilder<Duration>(
                    stream: _player.positionStream,
                    builder: (_, snap) {
                      final pos = snap.data ?? Duration.zero;
                      final dur = _player.duration ?? Duration.zero;
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 18,
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 4,
                                activeTrackColor: tokens.primary,
                                inactiveTrackColor: tokens.border,
                                thumbColor: tokens.primary,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 5,
                                ),
                                overlayShape: SliderComponentShape.noOverlay,
                              ),
                              child: Slider(
                                value: dur.inMilliseconds == 0
                                    ? 0
                                    : (pos.inMilliseconds / dur.inMilliseconds)
                                          .clamp(0, 1),
                                onChanged: (v) => _player.seek(
                                  Duration(
                                    milliseconds: (v * dur.inMilliseconds)
                                        .round(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                '${_fmt(pos)} / ${_fmt(dur)}',
                                style: text.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: tokens.text3,
                                ),
                              ),
                              const Spacer(),
                              Flexible(
                                child: Text(
                                  'Nghe và chọn đáp án',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.labelSmall?.copyWith(
                                    fontSize: 10,
                                    color: tokens.text3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
          ),
          if (speed != null) ...[const SizedBox(width: 7), speed],
        ],
      ),
    );
  }
}
