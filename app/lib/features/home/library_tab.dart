import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/offline/offline_pack.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/offline/offline_sync.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_buttons.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/responsive.dart';
import '../../core/ui/share_app_qr.dart';
import '../exam/exam_setup.dart';
import '../practice/session_controller.dart';
import 'exam_tab.dart';
import 'install_guide.dart';

String formatMb(int bytes) =>
    '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

/// “Thư viện” tab: downloaded packs, sync state, leaderboard and install tips.
class LibraryTab extends ConsumerWidget {
  const LibraryTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final packs = ref.watch(installedOfflinePacksProvider);
    final repo = ref.watch(offlinePackRepositoryProvider);
    final pendingResults =
        ref.watch(pendingResultsProvider).value ?? const <PendingResult>[];
    final catalog =
        ref.watch(examCatalogProvider).value ?? const <ExamTestInfo>[];
    final first = catalog.isEmpty ? null : catalog.first;

    return ContentMaxWidth(
      maxWidth: 1040,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 24),
        children: [
          const PanelIntro(
            title: 'Đề tải về & tiện ích',
            subtitle:
                'Học offline khi không có mạng, xem bảng xếp hạng và cài app lên màn hình chính.',
          ),
          const SizedBox(height: 16),
          if (pendingResults.isNotEmpty) ...[
            PendingSyncCard(count: pendingResults.length),
            const SizedBox(height: 12),
          ],
          SectionLine(
            title: 'Đề đã tải',
            color: tokens.primaryStrong,
            trailing: '${packs.length} gói · ${formatMb(repo.totalBytes)}',
          ),
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: packs.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('Chưa có đề nào được tải về máy.'),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < packs.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: tokens.border),
                        OfflinePackRow(pack: packs[i]),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 190,
                child: SecondaryButton(
                  label: 'Quản lý đề tải',
                  icon: AppIcons.offline,
                  onPressed: () => context.push('/offline'),
                ),
              ),
              SizedBox(
                width: 170,
                child: SecondaryButton(
                  label: 'Tải đề mới',
                  icon: AppIcons.upload,
                  onPressed: () => context.push('/offline'),
                ),
              ),
            ],
          ),
          if (first != null) ...[
            const SizedBox(height: 20),
            SectionLine(
              title: 'Bảng xếp hạng',
              color: tokens.reading,
              trailing: '${examTestShortLabel(first.testId)} Listening',
            ),
            const SizedBox(height: 8),
            AppCard(
              onTap: () => context.push(
                '/leaderboard/${first.testId}/${ExamSection.listening.name}',
              ),
              child: Row(
                children: [
                  AppIconTile(
                    icon: AppIcons.leaderboard,
                    color: tokens.reading,
                    background: tokens.readingSoft,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Xem bảng xếp hạng',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${examTestShortLabel(first.testId)} Listening · điểm, thời gian và thứ hạng',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(AppIcons.next, color: tokens.text3),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.home, size: 20, color: tokens.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Cài TOEIC Practice lên màn hình chính để mở nhanh và dùng offline ổn định hơn — hoặc chia sẻ cho bạn bè bằng mã QR.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (kIsWeb)
                      TextButton(
                        onPressed: () => showInstallGuide(context),
                        child: const Text('Cài app'),
                      ),
                    TextButton.icon(
                      onPressed: () => showShareAppDialog(context),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                      label: const Text('QR tải'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PendingSyncCard extends ConsumerStatefulWidget {
  const PendingSyncCard({super.key, required this.count});

  final int count;

  @override
  ConsumerState<PendingSyncCard> createState() => _PendingSyncCardState();
}

class _PendingSyncCardState extends ConsumerState<PendingSyncCard> {
  bool _syncing = false;

  Future<void> _sync() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    setState(() => _syncing = true);
    try {
      await ref.read(offlineSyncServiceProvider).flush(uid);
      ref.invalidate(pendingResultsProvider);
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppCard(
      color: tokens.primarySoft,
      borderColor: tokens.primaryBorder,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Row(
        children: [
          Icon(AppIcons.upload, color: tokens.primaryStrong),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${widget.count} kết quả đang chờ đồng bộ',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.text),
            ),
          ),
          TextButton(
            onPressed: _syncing ? null : _sync,
            child: Text(_syncing ? 'Đang sync…' : 'Đồng bộ ngay'),
          ),
        ],
      ),
    );
  }
}

class OfflinePackRow extends ConsumerWidget {
  const OfflinePackRow({super.key, required this.pack});

  final OfflinePackData pack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final listening = pack.meta.section == ExamSection.listening;
    final accent = listening ? tokens.listening : tokens.reading;
    final soft = listening ? tokens.listeningSoft : tokens.readingSoft;
    final border = listening ? tokens.listeningBorder : tokens.readingBorder;
    return InkWell(
      onTap: () {
        ref
            .read(sessionControllerProvider.notifier)
            .startExam(testId: pack.meta.testId, section: pack.meta.section);
        context.push('/practice/${pack.meta.section.parts.first}');
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: soft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border),
              ),
              alignment: Alignment.center,
              child: Text(
                examTestShortLabel(pack.meta.testId),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${examTestShortLabel(pack.meta.testId)} · ${pack.meta.section.label}',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatMb(pack.meta.sizeBytes)} · ${pack.meta.questionCount} câu · ${pack.meta.groupCount} nhóm',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: 1,
                      minHeight: 5,
                      color: accent,
                      backgroundColor: tokens.surface3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: tokens.correctSoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: tokens.correctBorder),
              ),
              child: Text(
                'Sẵn sàng',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: tokens.correct,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
