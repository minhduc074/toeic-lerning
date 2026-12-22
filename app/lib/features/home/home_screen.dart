import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/app_user.dart';
import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/study_group.dart';
import '../../core/offline/offline_pack.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/offline/offline_sync.dart';
import '../../core/theme/app_theme.dart';
import '../exam/exam_setup.dart';
import '../practice/session_controller.dart';
import '../practice/session_store.dart';
import '../practice/setup_sheet.dart';
import 'install_guide.dart';
import '../../core/update/update_checker.dart';
import '../groups/group_providers.dart';

class _Part {
  const _Part(this.no, this.name, this.desc, this.isListening);

  final int no;
  String get unit => switch (no) {
    3 || 4 => 'bộ',
    6 || 7 => 'đoạn',
    _ => 'câu',
  };
  final String name;
  final String desc;
  final bool isListening;
}

const _parts = [
  _Part(1, 'Photographs', 'Nghe mô tả ảnh', true),
  _Part(2, 'Question–Response', 'Nghe hỏi–đáp', true),
  _Part(3, 'Conversations', 'Nghe hội thoại', true),
  _Part(4, 'Talks', 'Nghe bài nói', true),
  _Part(5, 'Incomplete Sentences', 'Điền từ vào câu', false),
  _Part(6, 'Text Completion', 'Điền vào đoạn văn', false),
  _Part(7, 'Reading', 'Đọc hiểu', false),
];

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.setupPart, this.setupExam});

  /// Open the session setup for this part on arrival ("Phiên mới" on Result).
  final int? setupPart;

  /// Open the exam picker on arrival ("Đề mới" on an exam Result).
  final ExamSection? setupExam;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _unlockTaps = 10;
  static const _unlockTapGap = Duration(seconds: 2);
  int _taps = 0;
  DateTime? _lastTap;

  void _onAccountTap() {
    final now = DateTime.now();
    final last = _lastTap;
    _lastTap = now;
    final consecutive = last != null && now.difference(last) <= _unlockTapGap;
    _taps = consecutive ? _taps + 1 : 1;
    if (_taps < _unlockTaps) return;
    _taps = 0;
    ref.read(examsUnlockedProvider.notifier).unlock();
  }

  @override
  void initState() {
    super.initState();
    final part = widget.setupPart;
    if (part != null && part >= 1 && part <= 7) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showSessionSetup(context, part);
      });
    }
    final exam = widget.setupExam;
    if (exam != null && ref.read(examsUnlockedProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showExamSetup(context, exam);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AndroidUpdateChecker.promptIfNeeded(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final appUser = ref.watch(effectiveAppUserProvider).value;
    final tokens = context.tokens;
    final now = DateTime.now();
    final stats = appUser?.stats;
    final streak = stats?.currentStreak(now) ?? 0;
    final today = stats?.todayStats(now);
    final totalWrong = stats?.totalWrong ?? 0;
    final name = (appUser?.displayName ?? user?.displayName ?? '')
        .split(' ')
        .last;
    final examsUnlocked = ref.watch(examsUnlockedProvider);
    final loading = ref.watch(effectiveAppUserProvider).isLoading;
    final pending = ref.watch(pendingSessionProvider).value;
    final installedPacks = ref.watch(installedOfflinePacksProvider);
    final pendingResults =
        ref.watch(pendingResultsProvider).value ?? const <PendingResult>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(name.isEmpty ? 'TOEIC Practice' : 'Chào $name'),
        actions: [
          if (examsUnlocked)
            IconButton(
              tooltip: 'Đề tải về (offline)',
              icon: const Icon(Icons.download_for_offline_outlined),
              onPressed: () => context.push('/offline'),
            ),
          if (streak > 0 && examsUnlocked)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Chip(
                avatar: const Icon(
                  Icons.local_fire_department,
                  color: Color(0xFFEA580C),
                  size: 18,
                ),
                label: Text('$streak ngày'),
                visualDensity: VisualDensity.compact,
              ),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (v) {
              if (v == 'signout') {
                ref.read(authRepositoryProvider).signOut();
              } else if (v == 'install') {
                showInstallGuide(context);
              } else if (v == 'download-apk') {
                launchUrl(
                  Uri.parse(kReleaseUrl),
                  mode: LaunchMode.externalApplication,
                );
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _onAccountTap,
                  child: Text(
                    user?.email ?? user?.uid ?? 'Tài khoản',
                    key: const ValueKey('account-name'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              if (kIsWeb)
                const PopupMenuItem(
                  value: 'install',
                  child: Text('Cài lên màn hình chính'),
                ),
              if (kIsWeb)
                const PopupMenuItem(
                  value: 'download-apk',
                  child: Text('Tải APK Android'),
                ),
              const PopupMenuItem(value: 'signout', child: Text('Đăng xuất')),
            ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (!examsUnlocked)
                      const _LockedNotice()
                    else ...[
                      if (pending != null) ...[
                        _ResumeCard(pending: pending),
                        const SizedBox(height: 12),
                      ],
                      if (pendingResults.isNotEmpty) ...[
                        _PendingSyncCard(
                          count: pendingResults.length,
                          onSync: () => _syncPendingResults(),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _TodayCard(today: today),
                      const SizedBox(height: 20),
                      const _StudyGroupsCard(),
                      if (installedPacks.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _InstalledPacksCard(packs: installedPacks),
                      ],
                      const SizedBox(height: 20),
                      _SectionHeader(
                        'LÀM THEO ĐỀ',
                        Theme.of(context).colorScheme.primary,
                      ),
                      const _ExamCards(),
                      const SizedBox(height: 20),
                      _SectionHeader('LISTENING', tokens.listening),
                      _PartGrid(
                        parts: _parts.where((p) => p.isListening).toList(),
                      ),
                      const SizedBox(height: 20),
                      _SectionHeader('READING', tokens.reading),
                      _PartGrid(
                        parts: _parts.where((p) => !p.isListening).toList(),
                      ),
                      if (totalWrong > 0) ...[
                        const SizedBox(height: 20),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.replay),
                          label: Text('Ôn câu sai ($totalWrong)'),
                          onPressed: () => _pickWrongPart(context, appUser!),
                        ),
                      ],
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _pickWrongPart(BuildContext context, AppUser appUser) async {
    final part = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in _parts)
              if ((appUser.stats.forPart(p.no)?.wrong ?? 0) > 0)
                ListTile(
                  leading: CircleAvatar(child: Text('P${p.no}')),
                  title: Text(p.name),
                  trailing: Text(
                    '${appUser.stats.forPart(p.no)!.wrong} câu sai',
                  ),
                  onTap: () => Navigator.of(ctx).pop(p.no),
                ),
          ],
        ),
      ),
    );
    if (part != null && context.mounted) {
      showSessionSetup(context, part, source: SessionSource.wrong);
    }
  }

  Future<void> _syncPendingResults() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    await ref.read(offlineSyncServiceProvider).flush(uid);
    ref.invalidate(pendingResultsProvider);
  }
}

class _PendingSyncCard extends StatelessWidget {
  const _PendingSyncCard({required this.count, required this.onSync});

  final int count;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            const Icon(Icons.cloud_upload_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$count kết quả đang chờ đồng bộ',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            TextButton(onPressed: onSync, child: const Text('Đồng bộ ngay')),
          ],
        ),
      ),
    );
  }
}

class _InstalledPacksCard extends ConsumerStatefulWidget {
  const _InstalledPacksCard({required this.packs});

  final List<OfflinePackData> packs;

  @override
  ConsumerState<_InstalledPacksCard> createState() => _InstalledPacksCardState();
}

class _InstalledPacksCardState extends ConsumerState<_InstalledPacksCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final packs = widget.packs;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            dense: true,
            onTap: () => setState(() => _expanded = !_expanded),
            leading: Icon(Icons.offline_pin_outlined, color: tokens.correct),
            title: Text(
              'ĐỀ ĐÃ TẢI',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: tokens.correct,
                letterSpacing: 1.2,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => context.push('/offline'),
                  child: const Text('Quản lý'),
                ),
                Icon(_expanded ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final pack in packs)
                    ActionChip(
                      avatar: Icon(
                        pack.meta.section == ExamSection.listening
                            ? Icons.headphones_outlined
                            : Icons.menu_book_outlined,
                        size: 18,
                      ),
                      label: Text(
                        '${examTestShortLabel(pack.meta.testId)} · '
                        '${pack.meta.section.label}',
                      ),
                      onPressed: () {
                        ref
                            .read(sessionControllerProvider.notifier)
                            .startExam(
                              testId: pack.meta.testId,
                              section: pack.meta.section,
                            );
                        context.push(
                          '/practice/${pack.meta.section.parts.first}',
                        );
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StudyGroupsCard extends ConsumerWidget {
  const _StudyGroupsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    final groups = uid == null
        ? const <StudyGroup>[]
        : ref.watch(myStudyGroupsProvider(uid)).value ?? const [];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            onTap: () => context.push('/groups'),
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
              child: Icon(
                Icons.groups_2_outlined,
                color: Theme.of(context).colorScheme.onTertiaryContainer,
              ),
            ),
            title: const Text(
              'Học nhóm',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              groups.isEmpty
                  ? 'Tạo nhóm hoặc tham gia bằng mã'
                  : 'Nhóm đã lưu trên tài khoản của bạn',
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),
          if (groups.isNotEmpty) const Divider(height: 1),
          for (final group in groups.take(3))
            ListTile(
              dense: true,
              onTap: () => context.push('/groups/${group.id}'),
              title: Text(
                group.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                group.activeRoundId == null
                    ? '${group.memberUids.length} thành viên'
                    : 'Có bài nhóm đang mở · ${group.memberUids.length} thành viên',
              ),
              trailing: group.activeRoundId == null
                  ? const Icon(Icons.chevron_right)
                  : const Icon(Icons.play_circle_outline),
            ),
        ],
      ),
    );
  }
}

/// Shown instead of all learning content until the account is unlocked.
class _LockedNotice extends StatelessWidget {
  const _LockedNotice();

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_outlined, size: 40),
          SizedBox(height: 12),
          Text(
            'Chưa có dữ liệu',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 4),
          Text(
            'Dữ liệu đang được nhập — quay lại sau nhé.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _ResumeCard extends ConsumerWidget {
  const _ResumeCard({required this.pending});

  final PendingSession pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(sessionControllerProvider.notifier);
    final answered = pending.answers.length;
    final what = pending.section == null
        ? 'Part ${pending.part}'
        : 'Đề ${examTestShortLabel(pending.testId)} ${pending.section!.label}';
    final modeLabel = pending.section != null
        ? 'Làm theo đề'
        : pending.mode == SessionMode.test
        ? 'Thi thử'
        : 'Luyện tập';
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.history),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Phiên dang dở: $what · $modeLabel · '
                    '${pending.groupIndex + 1}/${pending.groupIds.length} · '
                    '$answered câu đã trả lời',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: ctrl.discardPending,
                  child: const Text('Bỏ'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Tiếp tục'),
                  onPressed: () {
                    final s = ref.read(sessionControllerProvider);
                    // still in memory (e.g. Android back) → just go back to it
                    if (s?.sessionId != pending.sessionId ||
                        s?.phase != PracticePhase.ready) {
                      ctrl.resume();
                    }
                    context.push('/practice/${pending.part}');
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamCards extends StatelessWidget {
  const _ExamCards();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 560;
        const listening = _ExamCard(section: ExamSection.listening);
        const reading = _ExamCard(section: ExamSection.reading);
        if (wide) {
          return const Row(
            children: [
              Expanded(child: listening),
              SizedBox(width: 12),
              Expanded(child: reading),
            ],
          );
        }
        return const Column(
          children: [listening, SizedBox(height: 12), reading],
        );
      },
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.section});

  final ExamSection section;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final accent = section == ExamSection.listening
        ? tokens.listening
        : tokens.reading;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showExamSetup(context, section),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: accent.withValues(alpha: 0.14),
                child: Icon(
                  section == ExamSection.listening
                      ? Icons.headphones_outlined
                      : Icons.menu_book_outlined,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Làm đề ${section.label}',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      section.homeSubtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.today});

  final DayStats? today;

  @override
  Widget build(BuildContext context) {
    final t = today;
    final text = Theme.of(context).textTheme;
    final pct = t == null || t.answered == 0
        ? null
        : (t.correct * 100 / t.answered).round();
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.today_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                t == null || t.answered == 0
                    ? 'Hôm nay chưa luyện câu nào — chọn một Part để bắt đầu.'
                    : 'Hôm nay: ${t.answered} câu · $pct% đúng',
                style: text.titleSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, this.color);

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(color: color, letterSpacing: 1.2),
      ),
    );
  }
}

class _PartGrid extends StatelessWidget {
  const _PartGrid({required this.parts});

  final List<_Part> parts;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < parts.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _PartCard(part: parts[i])),
                  const SizedBox(width: 10),
                  Expanded(
                    child: i + 1 < parts.length
                        ? _PartCard(part: parts[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PartCard extends ConsumerWidget {
  const _PartCard({required this.part});

  final _Part part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final accent = part.isListening ? tokens.listening : tokens.reading;
    final stats = ref.watch(appUserProvider).value?.stats.forPart(part.no);
    final answered = stats?.answered ?? 0;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showSessionSetup(context, part.no),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'P${part.no}',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (answered > 0)
                    Text(
                      '${(stats!.accuracy * 100).round()}%',
                      style: text.labelLarge?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
