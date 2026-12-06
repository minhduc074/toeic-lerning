import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/models/leaderboard.dart';
import '../../core/theme/app_theme.dart';
import '../exam/exam_setup.dart';

final _topProvider = FutureProvider.autoDispose
    .family<List<LeaderboardEntry>, String>(
      (ref, board) => ref.watch(leaderboardRepositoryProvider).top(board),
    );

/// The signed-in user's entry on [board] and its rank, if they have one.
final _myRankProvider = FutureProvider.autoDispose
    .family<({LeaderboardEntry entry, int rank})?, String>((ref, board) async {
      final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
      if (uid == null) return null;
      final repo = ref.watch(leaderboardRepositoryProvider);
      final entry = await repo.mine(board, uid);
      if (entry == null) return null;
      return (entry: entry, rank: await repo.rankOf(board, entry));
    });

/// Ranking of one exam section (listening/reading) of one test.
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({
    super.key,
    required this.testId,
    required this.section,
  });

  final String testId;
  final ExamSection section;

  String get _board => leaderboardBoardId(testId, section);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
    final profile = ref.watch(appUserProvider).value;
    final top = ref.watch(_topProvider(_board));
    final mine = ref.watch(_myRankProvider(_board)).value;
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Xếp hạng ${section.label} · ${examTestShortLabel(testId)}',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: RefreshIndicator(
            onRefresh: () async {
              ref
                ..invalidate(_topProvider(_board))
                ..invalidate(_myRankProvider(_board));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hiện tên tôi trên bảng xếp hạng'),
                  subtitle: const Text(
                    'Tắt thì người khác chỉ thấy "Ẩn danh" cho các đề bạn đã làm.',
                  ),
                  value: profile?.settings.showOnLeaderboard ?? true,
                  onChanged: profile == null
                      ? null
                      : (v) => _setShowName(ref, v),
                ),
                const SizedBox(height: 8),
                if (mine != null)
                  Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: ListTile(
                      leading: CircleAvatar(child: Text('#${mine.rank}')),
                      title: const Text('Hạng của bạn'),
                      subtitle: Text(
                        '${mine.entry.correct}/${mine.entry.total} câu đúng · '
                        '${_fmtDuration(mine.entry.durationSec)}',
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                top.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Không tải được bảng xếp hạng: $e'),
                  ),
                  data: (entries) {
                    if (entries.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Chưa có ai hoàn thành phần này. Hãy là người đầu tiên!',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final (i, e) in entries.indexed)
                          _RankRow(
                            rank: i + 1,
                            entry: e,
                            isMe: e.uid == uid,
                            accent: tokens.reading,
                            text: text,
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _setShowName(WidgetRef ref, bool show) async {
    final uid = ref.read(authStateProvider).value?.uid;
    final user = ref.read(authStateProvider).value;
    final profile = ref.read(appUserProvider).value;
    if (uid == null || profile == null) return;
    final tests = await ref.read(examCatalogProvider.future);
    await ref
        .read(userRepositoryProvider)
        .updateSettings(
          uid,
          profile.settings.copyWith(showOnLeaderboard: show),
        );
    await ref
        .read(leaderboardRepositoryProvider)
        .setAnonymous(
          uid: uid,
          boards: [
            for (final t in tests)
              for (final s in ExamSection.values)
                if (t.statusFor(s).questionCount > 0)
                  leaderboardBoardId(t.testId, s),
          ],
          anonymous: !show,
          displayName: profile.displayName ?? user?.displayName,
          photoUrl: profile.photoUrl ?? user?.photoURL,
        );
    ref
      ..invalidate(_topProvider(_board))
      ..invalidate(_myRankProvider(_board));
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.entry,
    required this.isMe,
    required this.accent,
    required this.text,
  });

  final int rank;
  final LeaderboardEntry entry;
  final bool isMe;
  final Color accent;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    final photo = entry.anonymous ? null : entry.photoUrl;
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      color: isMe ? accent.withValues(alpha: 0.12) : null,
      child: ListTile(
        leading: SizedBox(
          width: 88,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '$rank',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              CircleAvatar(
                radius: 16,
                backgroundImage: photo == null ? null : NetworkImage(photo),
                child: photo == null
                    ? Text(entry.name.substring(0, 1).toUpperCase())
                    : null,
              ),
            ],
          ),
        ),
        title: Text(
          isMe ? '${entry.name} (bạn)' : entry.name,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(_fmtDuration(entry.durationSec)),
        trailing: Text(
          '${entry.correct}/${entry.total}',
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

String _fmtDuration(int sec) =>
    '${sec ~/ 60}p${(sec % 60).toString().padLeft(2, '0')}s';
