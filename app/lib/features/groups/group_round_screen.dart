import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/firebase/study_group_repository.dart';
import '../../core/models/exam.dart';
import '../../core/models/study_group.dart';
import '../practice/session_controller.dart';
import 'group_providers.dart';

class GroupRoundStatusCard extends ConsumerWidget {
  const GroupRoundStatusCard({super.key, required this.gid, required this.rid});

  final String gid;
  final String rid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final round = ref.watch(groupRoundProvider((gid, rid)));
    return round.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, _) => Text('Không tải được bài nhóm: $error'),
      data: (value) {
        if (value == null) return const SizedBox.shrink();
        final status = switch (value.status) {
          RoundStatus.lobby => 'Đang chờ bắt đầu',
          RoundStatus.running => 'Đang làm bài',
          RoundStatus.closed => 'Đã đóng',
        };
        return Card(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: ListTile(
            leading: const Icon(Icons.groups_2_outlined),
            title: Text(value.label),
            subtitle: Text('$status · ${value.questionCount} câu'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/groups/$gid/rounds/$rid'),
          ),
        );
      },
    );
  }
}

class GroupRoundHistory extends ConsumerWidget {
  const GroupRoundHistory({
    super.key,
    required this.gid,
    required this.activeRoundId,
  });

  final String gid;
  final String? activeRoundId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rounds = ref.watch(recentGroupRoundsProvider(gid));
    return rounds.maybeWhen(
      data: (items) {
        final past = items.where((round) => round.id != activeRoundId).toList();
        if (past.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'BÀI GẦN ĐÂY',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final round in past.take(10))
                    ListTile(
                      leading: Icon(
                        round.status == RoundStatus.closed
                            ? Icons.task_alt
                            : Icons.play_circle_outline,
                      ),
                      title: Text(round.label),
                      subtitle: Text(
                        '${round.questionCount} câu · ${_statusLabel(round.status)}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          context.push('/groups/$gid/rounds/${round.id}'),
                    ),
                ],
              ),
            ),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class GroupRoundScreen extends ConsumerWidget {
  const GroupRoundScreen({super.key, required this.gid, required this.rid});

  final String gid;
  final String rid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final round = ref.watch(groupRoundProvider((gid, rid)));
    final participants = ref.watch(roundParticipantsProvider((gid, rid)));
    final group = ref.watch(studyGroupProvider(gid));

    return Scaffold(
      appBar: AppBar(title: const Text('Bài nhóm')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: round.when(
            loading: () => const CircularProgressIndicator(),
            error: (error, _) => _RoundMessage(
              message: 'Không tải được bài nhóm: $error',
              onHome: () => context.go('/groups/$gid'),
            ),
            data: (value) {
              if (value == null) {
                return _RoundMessage(
                  message: 'Bài nhóm không còn tồn tại.',
                  onHome: () => context.go('/groups/$gid'),
                );
              }
              return group.when(
                loading: () => const CircularProgressIndicator(),
                error: (_, _) => _RoundMessage(
                  message: 'Không tải được thành viên nhóm.',
                  onHome: () => context.go('/groups/$gid'),
                ),
                data: (groupValue) {
                  if (groupValue == null) {
                    return _RoundMessage(
                      message: 'Nhóm không còn tồn tại.',
                      onHome: () => context.go('/groups'),
                    );
                  }
                  return participants.when(
                    loading: () => const CircularProgressIndicator(),
                    error: (error, _) => _RoundMessage(
                      message: 'Không tải được phòng chờ: $error',
                      onHome: () => context.go('/groups/$gid'),
                    ),
                    data: (people) => _RoundBody(
                      gid: gid,
                      round: value,
                      group: groupValue,
                      people: people,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

final _autoLaunchKeys = <String>{};

class _RoundBody extends ConsumerWidget {
  const _RoundBody({
    required this.gid,
    required this.round,
    required this.group,
    required this.people,
  });

  final String gid;
  final GroupRound round;
  final StudyGroup group;
  final List<RoundParticipant> people;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    if (user == null) return const CircularProgressIndicator();
    final uid = user.uid;
    final me = people.where((person) => person.uid == uid).firstOrNull;
    final isOwner = group.isOwner(uid);
    final showResults =
        me?.submitted == true || round.status == RoundStatus.closed;
    final orderedPeople = showResults ? sortRoundResults(people) : people;

    // Members auto-enter after the owner presses Start. The owner is launched
    // directly by the Start action instead of waiting for this rebuild.
    if (!isOwner &&
        round.status == RoundStatus.running &&
        me?.status == ParticipantStatus.joined) {
      final key = '${round.id}:$uid';
      if (_autoLaunchKeys.add(key)) {
        final audioMode = me!.audioMode;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            _launchSession(context, ref, user, audioMode);
          }
        });
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  round.label,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  '${round.questionCount} câu · ${_statusLabel(round.status)}',
                ),
                const SizedBox(height: 4),
                Text(
                  _roundBehaviorDescription(round),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (round.status != RoundStatus.closed && me == null)
          FilledButton.icon(
            onPressed: () => round.status == RoundStatus.lobby
                ? _join(context, ref, user)
                : _startSession(context, ref, user, null),
            icon: const Icon(Icons.login),
            label: Text(
              round.status == RoundStatus.lobby
                  ? 'Vào phòng chờ'
                  : 'Tham gia bài đang làm',
            ),
          ),
        if (round.status == RoundStatus.lobby && me != null)
          Card(
            color: Theme.of(context).colorScheme.tertiaryContainer,
            child: const ListTile(
              leading: Icon(Icons.hourglass_top),
              title: Text('Bạn đã vào phòng chờ'),
              subtitle: Text(
                'Trưởng nhóm sẽ bắt đầu bài khi mọi người sẵn sàng.',
              ),
            ),
          ),
        if (round.status == RoundStatus.lobby &&
            round.leaderAudio &&
            round.section == ExamSection.listening &&
            me != null &&
            !isOwner) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _changeAudioMode(context, ref, user, me),
            icon: const Icon(Icons.headphones_outlined),
            label: Text(
              me.audioMode == AudioRole.speaker
                  ? 'Nghe loa trưởng nhóm'
                  : 'Đang tự nghe · Đổi cách nghe',
            ),
          ),
        ],
        if (round.status == RoundStatus.lobby && isOwner && me != null) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => _startRound(context, ref, user, me),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Bắt đầu bài nhóm'),
          ),
        ],
        if (me != null &&
            (round.status == RoundStatus.running ||
                round.status == RoundStatus.closed) &&
            !me.submitted)
          FilledButton.icon(
            onPressed: () => _startSession(context, ref, user, me),
            icon: const Icon(Icons.play_arrow),
            label: Text(
              me.status == ParticipantStatus.doing
                  ? 'Mở lại bài đang làm'
                  : 'Bắt đầu làm bài',
            ),
          ),
        if (round.status == RoundStatus.closed && me == null)
          const Card(
            child: ListTile(
              leading: Icon(Icons.lock_outline),
              title: Text('Bài đã đóng'),
              subtitle: Text('Không thể tham gia bài này nữa.'),
            ),
          ),
        if (me?.submitted == true)
          Card(
            color: Theme.of(context).colorScheme.tertiaryContainer,
            child: const ListTile(
              leading: Icon(Icons.check_circle_outline),
              title: Text('Bạn đã nộp bài'),
              subtitle: Text('Điểm của mọi người đang được ẩn mặc định.'),
            ),
          ),
        if (me?.submitted == true)
          SwitchListTile(
            value: me!.showScore,
            onChanged: (show) =>
                _setScoreVisibility(context, ref, uid, me, show),
            title: const Text('Hiện điểm của tôi với nhóm'),
            subtitle: Text(
              me.showScore
                  ? 'Các thành viên có thể thấy số câu đúng.'
                  : 'Mặc định ẩn; điểm chưa được chia sẻ.',
            ),
          ),
        if (round.status != RoundStatus.closed && isOwner) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: round.status == RoundStatus.running
                ? () => _closeRound(context, ref)
                : null,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Đóng bài'),
          ),
        ],
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                'THÀNH VIÊN',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text('${people.length}/${group.memberUids.length}'),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          clipBehavior: Clip.antiAlias,
          child: people.isEmpty
              ? const ListTile(
                  leading: Icon(Icons.people_outline),
                  title: Text('Chưa có ai vào phòng chờ'),
                )
              : Column(
                  children: [
                    for (final person in orderedPeople)
                      ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            (groupMemberName(person.name)
                                        .characters
                                        .firstOrNull ??
                                    '?')
                                .toUpperCase(),
                          ),
                        ),
                        title: Text(groupMemberName(person.name)),
                        subtitle: Text(_participantStatus(person)),
                        trailing: showResults && person.scoreVisible
                            ? Text('${person.correct}/${person.total}')
                            : showResults && person.submitted
                            ? const Text('Điểm ẩn')
                            : person.submitted
                            ? const Text('Đã nộp')
                            : null,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => context.go('/groups/$gid'),
          icon: const Icon(Icons.group_outlined),
          label: const Text('Quay lại nhóm'),
        ),
      ],
    );
  }

  Future<void> _join(BuildContext context, WidgetRef ref, User user) async {
    try {
      final mode = await _chooseAudioMode(context, user);
      if (mode == null || !context.mounted) return;
      await ref
          .read(studyGroupRepositoryProvider)
          .joinRound(
            gid: gid,
            rid: round.id,
            me: _profile(ref, user),
            audioMode: mode,
          );
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Không vào được phòng: $error');
      }
    }
  }

  Future<void> _startRound(
    BuildContext context,
    WidgetRef ref,
    User user,
    RoundParticipant participant,
  ) async {
    try {
      await ref.read(studyGroupRepositoryProvider).startRound(gid, round.id);
      if (context.mounted) {
        await _launchSession(context, ref, user, participant.audioMode);
      }
    } catch (error) {
      if (context.mounted) _showMessage(context, 'Không bắt đầu được: $error');
    }
  }

  Future<void> _startSession(
    BuildContext context,
    WidgetRef ref,
    User user,
    RoundParticipant? participant,
  ) async {
    final mode =
        participant?.audioMode ?? await _chooseAudioMode(context, user);
    if (mode == null || !context.mounted) return;
    await _launchSession(context, ref, user, mode);
  }

  Future<void> _launchSession(
    BuildContext context,
    WidgetRef ref,
    User user,
    AudioRole audioMode,
  ) async {
    try {
      final pending = await ref.read(pendingSessionProvider.future);
      if (!context.mounted) return;
      if (pending != null &&
          pending.studyGroupId == gid &&
          pending.roundId == round.id) {
        final resumed = await ref
            .read(sessionControllerProvider.notifier)
            .resume();
        if (resumed && context.mounted) {
          context.go('/practice/${round.section.parts.first}');
        }
        return;
      }
      if (pending != null) {
        final replace = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Thay phiên đang làm?'),
            content: const Text(
              'Thiết bị chỉ lưu một phiên dở. Nếu tiếp tục bài nhóm, '
              'phiên hiện tại sẽ bị thay thế.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Giữ phiên hiện tại'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Tiếp tục bài nhóm'),
              ),
            ],
          ),
        );
        if (replace != true || !context.mounted) return;
        await ref.read(sessionControllerProvider.notifier).discardPending();
      }
      await ref
          .read(sessionControllerProvider.notifier)
          .startGroupRound(
            gid: gid,
            round: round,
            me: _profile(ref, user),
            audioMode: audioMode,
          );
      final state = ref.read(sessionControllerProvider);
      if (state?.phase == PracticePhase.ready && context.mounted) {
        context.go('/practice/${round.section.parts.first}');
      } else if (context.mounted) {
        _showMessage(
          context,
          state?.error ?? 'Không tải được câu hỏi của bài.',
        );
      }
    } catch (error) {
      if (context.mounted) _showMessage(context, 'Không mở được bài: $error');
    }
  }

  Future<AudioRole?> _chooseAudioMode(
    BuildContext context,
    User user, {
    AudioRole initial = AudioRole.own,
  }) async {
    if (!round.leaderAudio || round.section != ExamSection.listening) {
      return AudioRole.own;
    }
    if (group.isOwner(user.uid)) return AudioRole.host;
    return showDialog<AudioRole>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Chọn cách nghe'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, AudioRole.own),
            child: ListTile(
              leading: Icon(
                initial == AudioRole.own
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: const Text('Tự nghe trên máy'),
              subtitle: const Text('Audio phát trên thiết bị của bạn.'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, AudioRole.speaker),
            child: ListTile(
              leading: Icon(
                initial == AudioRole.speaker
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: const Text('Nghe loa trưởng nhóm'),
              subtitle: const Text('Không tải hoặc phát audio trên máy này.'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changeAudioMode(
    BuildContext context,
    WidgetRef ref,
    User user,
    RoundParticipant participant,
  ) async {
    final mode = await _chooseAudioMode(
      context,
      user,
      initial: participant.audioMode,
    );
    if (mode == null || !context.mounted) return;
    try {
      await ref
          .read(studyGroupRepositoryProvider)
          .setAudioMode(gid, round.id, user.uid, mode);
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Không đổi được cách nghe: $error');
      }
    }
  }

  Future<void> _setScoreVisibility(
    BuildContext context,
    WidgetRef ref,
    String uid,
    RoundParticipant participant,
    bool show,
  ) async {
    try {
      final session = show && participant.sessionId != null
          ? await ref
                .read(progressRepositoryProvider)
                .getSession(uid, participant.sessionId!)
          : null;
      if (show && session == null) {
        throw StateError('Không tìm thấy kết quả cá nhân để chia sẻ.');
      }
      await ref
          .read(studyGroupRepositoryProvider)
          .setShowScore(
            gid: gid,
            rid: round.id,
            uid: uid,
            show: show,
            correct: session?.correct,
            durationSec: session?.durationSec,
          );
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Không cập nhật được điểm: $error');
      }
    }
  }

  Future<void> _closeRound(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đóng bài nhóm?'),
        content: const Text(
          'Thành viên chưa vào bài sẽ không thể tham gia sau khi đóng.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Đóng bài'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(studyGroupRepositoryProvider).closeRound(group, round.id);
    } catch (error) {
      if (context.mounted) _showMessage(context, 'Không đóng được bài: $error');
    }
  }
}

GroupProfile _profile(WidgetRef ref, User user) {
  final profile = ref.read(appUserProvider).value;
  return (
    uid: user.uid,
    name: resolveGroupProfileName(
      profileName: profile?.displayName,
      authName: user.displayName,
      email: user.email,
    ),
    photoUrl: profile?.photoUrl ?? user.photoURL,
  );
}

String _statusLabel(RoundStatus status) => switch (status) {
  RoundStatus.lobby => 'Phòng chờ',
  RoundStatus.running => 'Đang làm',
  RoundStatus.closed => 'Đã đóng',
};

String _roundBehaviorDescription(GroupRound round) {
  if (round.section == ExamSection.reading) {
    final minutes = (75 * round.questionCount / 100).ceil();
    return 'Làm trong khoảng $minutes phút theo nhịp đề thật, được quay lại '
        'sửa đáp án. Đáp án chỉ hiện sau khi nộp bài.';
  }
  if (round.leaderAudio) {
    return 'Trưởng nhóm phát loa và được tua lại; người nghe loa tự chuyển '
        'câu, không phát audio trên máy mình. Người tự nghe nghe 1 lần. '
        'Đáp án chỉ hiện sau khi nộp bài.';
  }
  return round.section.behaviorDescription;
}

String _participantStatus(RoundParticipant person) => switch (person.status) {
  ParticipantStatus.joined => 'Trong phòng chờ',
  ParticipantStatus.doing => 'Đang làm bài',
  ParticipantStatus.submitted =>
    person.scoreVisible ? 'Đã nộp · hiện điểm' : 'Đã nộp · điểm ẩn',
};

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), duration: const Duration(seconds: 5)),
  );
}

class _RoundMessage extends StatelessWidget {
  const _RoundMessage({required this.message, required this.onHome});

  final String message;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onHome,
          icon: const Icon(Icons.arrow_back),
          label: const Text('Quay lại'),
        ),
      ],
    ),
  );
}
