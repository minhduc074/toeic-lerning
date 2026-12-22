import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/exam.dart';
import '../../core/offline/connectivity.dart';
import '../../core/offline/offline_pack.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../exam/exam_setup.dart';
import 'offline_packs_controller.dart';

String _mb(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

class OfflinePacksScreen extends ConsumerWidget {
  const OfflinePacksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(examCatalogProvider);
    final online = ref.watch(onlineProvider).value ?? true;
    ref.watch(offlinePackChangesProvider);
    final repo = ref.watch(offlinePackRepositoryProvider);
    final downloads = ref.watch(offlineDownloadsControllerProvider);
    final currentVersion = ref.watch(offlineContentVersionProvider).value;
    final installed = repo.installedPacks;

    return Scaffold(
      appBar: AppBar(title: const Text('Đề tải về')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (!online)
                Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(Icons.cloud_off_outlined),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Đang offline — chỉ các đề đã tải mới làm được. '
                            'Kết nối mạng để tải thêm đề.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (!online) const SizedBox(height: 12),
              Text(
                'Tải đề về để làm khi không có mạng. Dữ liệu được lưu trên '
                'thiết bị này; mỗi đề gồm Listening và Reading.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              catalog.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      Text('Không tải được danh sách đề: $error'),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text('Thử lại'),
                        onPressed: () => ref.invalidate(examCatalogProvider),
                      ),
                    ],
                  ),
                ),
                data: (tests) {
                  final byId = {for (final test in tests) test.testId: test};
                  for (final pack in installed) {
                    byId.putIfAbsent(
                      pack.meta.testId,
                      () => ExamTestInfo(
                        testId: pack.meta.testId,
                        sections: const {},
                      ),
                    );
                  }
                  final ids = byId.keys.toList()..sort();
                  if (ids.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'Chưa có đề nào để tải.',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final id in ids)
                        _TestCard(
                          test: byId[id]!,
                          downloads: downloads,
                          online: online,
                          currentVersion: currentVersion,
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Đã dùng: ${_mb(repo.totalBytes)}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              if (kIsWeb)
                Text(
                  'Trên trình duyệt, dữ liệu nằm trong bộ nhớ của trang web '
                  '(IndexedDB). Nên cài PWA vào màn hình chính để trình duyệt '
                  'ít xoá dữ liệu hơn.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TestCard extends ConsumerWidget {
  const _TestCard({
    required this.test,
    required this.downloads,
    required this.online,
    required this.currentVersion,
  });

  final ExamTestInfo test;
  final Map<String, OfflineDownloadState> downloads;
  final bool online;
  final int? currentVersion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(offlinePackRepositoryProvider);
    final controller = ref.read(offlineDownloadsControllerProvider.notifier);
    final bothInstalled = [
      for (final section in ExamSection.values)
        repo.packFor(OfflinePackKey(test.testId, section)) != null,
    ].every((installed) => installed);
    final anyDownloading = [
      for (final section in ExamSection.values)
        downloads[OfflinePackKey(test.testId, section).id]?.downloading == true,
    ].any((downloading) => downloading);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    test.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!bothInstalled)
                  TextButton.icon(
                    icon: const Icon(Icons.download_for_offline_outlined),
                    label: const Text('Tải cả đề'),
                    onPressed: online && !anyDownloading
                        ? () => controller.downloadAll(test.testId)
                        : null,
                  ),
              ],
            ),
            for (final section in ExamSection.values)
              _SectionRow(
                test: test,
                section: section,
                downloads: downloads,
                online: online,
                currentVersion: currentVersion,
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionRow extends ConsumerWidget {
  const _SectionRow({
    required this.test,
    required this.section,
    required this.downloads,
    required this.online,
    required this.currentVersion,
  });

  final ExamTestInfo test;
  final ExamSection section;
  final Map<String, OfflineDownloadState> downloads;
  final bool online;
  final int? currentVersion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final key = OfflinePackKey(test.testId, section);
    final repo = ref.watch(offlinePackRepositoryProvider);
    final controller = ref.read(offlineDownloadsControllerProvider.notifier);
    final pack = repo.packFor(key);
    final download = downloads[key.id];
    final downloading = download?.downloading ?? false;
    final error = download?.error;
    final stale =
        pack != null &&
        currentVersion != null &&
        currentVersion != pack.meta.contentVersion;
    final accent = section == ExamSection.listening
        ? tokens.listening
        : tokens.reading;
    final status = test.statusFor(section);
    final questionCount = pack?.meta.questionCount ?? status.questionCount;
    final String subtitle;
    if (downloading) {
      subtitle =
          'Đang tải · ${download?.doneFiles ?? 0}/${download?.totalFiles ?? 0} file'
          ' · ${_mb(download?.doneBytes ?? 0)}';
    } else if (error != null) {
      subtitle = 'Lỗi tải: $error';
    } else if (pack != null) {
      subtitle =
          'Đã tải · ${_mb(pack.meta.sizeBytes)} · $questionCount câu'
          '${stale ? ' · Có bản mới' : ''}';
    } else {
      subtitle = online ? 'Chưa tải' : 'Chưa tải · cần mạng';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            section == ExamSection.listening
                ? Icons.headphones_outlined
                : Icons.menu_book_outlined,
            color: accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: error != null
                        ? tokens.wrong
                        : stale
                        ? tokens.reading
                        : null,
                  ),
                ),
                if (downloading)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: LinearProgressIndicator(
                      value: (download?.totalFiles ?? 0) > 0
                          ? download!.fraction
                          : null,
                      minHeight: 3,
                    ),
                  ),
              ],
            ),
          ),
          if (downloading)
            TextButton(
              onPressed: () => controller.cancel(key),
              child: const Text('Huỷ'),
            )
          else if (pack != null) ...[
            IconButton(
              tooltip: stale ? 'Cập nhật' : 'Tải lại',
              icon: Icon(stale ? Icons.system_update_alt : Icons.refresh),
              onPressed: online ? () => controller.download(key) : null,
            ),
            IconButton(
              tooltip: 'Xoá đề đã tải',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, ref, pack),
            ),
          ] else
            FilledButton.tonal(
              onPressed: online ? () => controller.download(key) : null,
              child: const Text('Tải'),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    OfflinePackData pack,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá đề đã tải?'),
        content: Text(
          'Xoá ${examTestShortLabel(pack.meta.testId)} ${pack.meta.section.label} '
          'khỏi thiết bị? Bạn sẽ cần mạng để làm đề này.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await ref.read(offlineDownloadsControllerProvider.notifier).delete(pack.key);
    }
  }
}
