import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/offline/connectivity.dart';
import '../../core/offline/offline_pack.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../offline/offline_packs_controller.dart';
import '../practice/session_controller.dart';

/// Exams available in the published bank, cached for the app session. Offline
/// this falls back to the catalog built from downloaded packs.
final examCatalogProvider = FutureProvider<List<ExamTestInfo>>((ref) async {
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) return const [];
  return ref.watch(contentRepositoryProvider).examCatalog();
});

/// Hidden exam section. Unlocked per account (`users/{uid}.examsUnlocked`),
/// so it survives reloads and applies only to the account that unlocked it.
final examsUnlockedProvider = NotifierProvider<ExamsUnlocked, bool>(
  ExamsUnlocked.new,
);

class ExamsUnlocked extends Notifier<bool> {
  @override
  bool build() => ref.watch(appUserProvider).value?.examsUnlocked ?? false;

  void unlock() {
    if (state) return;
    state = true;
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid != null) {
      ref.read(userRepositoryProvider).setExamsUnlocked(uid).ignore();
    }
  }
}

/// Bottom sheet to pick one exam and do its full listening/reading section.
Future<void> showExamSetup(BuildContext context, ExamSection section) {
  final size = MediaQuery.sizeOf(context);
  final sheet = _ExamSetupSheet(section: section);
  if (size.width >= 900) {
    return showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 620,
            maxHeight: size.height * 0.88,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Material(color: dialogContext.tokens.surface, child: sheet),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: sheet,
    ),
  );
}

class _ExamSetupSheet extends ConsumerStatefulWidget {
  const _ExamSetupSheet({required this.section});

  final ExamSection section;

  @override
  ConsumerState<_ExamSetupSheet> createState() => _ExamSetupSheetState();
}

class _ExamSetupSheetState extends ConsumerState<_ExamSetupSheet> {
  late final _fromCtrl = TextEditingController(
    text: '${widget.section.firstQuestionNo}',
  );
  late final _toCtrl = TextEditingController(
    text: '${widget.section.lastQuestionNo}',
  );

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  ExamSection get section => widget.section;

  int get _from => int.tryParse(_fromCtrl.text) ?? 0;
  int get _to => int.tryParse(_toCtrl.text) ?? 0;
  bool get _isFull =>
      _from == section.firstQuestionNo && _to == section.lastQuestionNo;

  /// Why the chosen range cannot start, or null when it can.
  String? get _rangeError {
    final lo = section.firstQuestionNo;
    final hi = section.lastQuestionNo;
    if (_from < lo || _to > hi) return 'Chọn trong khoảng câu $lo–$hi.';
    if (_from > _to) return 'Câu bắt đầu phải nhỏ hơn hoặc bằng câu kết thúc.';
    return null;
  }

  void _resetRange() {
    _fromCtrl.text = '${section.firstQuestionNo}';
    _toCtrl.text = '${section.lastQuestionNo}';
    setState(() {});
  }

  Widget _rangeField(TextEditingController controller, String label) =>
      TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label, isDense: true),
        onChanged: (_) => setState(() {}),
      );

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(examCatalogProvider);
    final tokens = context.tokens;
    final accent = section == ExamSection.listening
        ? tokens.listening
        : tokens.reading;
    final rangeError = _rangeError;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    section == ExamSection.listening
                        ? Icons.headphones_outlined
                        : Icons.menu_book_outlined,
                    color: accent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Chọn đề ${section.label}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tải lại danh sách đề',
                    onPressed: () => ref.invalidate(examCatalogProvider),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                section.behaviorDescription,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Text(
                'Phạm vi câu',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _rangeField(_fromCtrl, 'Từ câu')),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('–'),
                  ),
                  Expanded(child: _rangeField(_toCtrl, 'Đến câu')),
                  TextButton(
                    onPressed: _isFull ? null : _resetRange,
                    child: const Text('Cả đề'),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 12),
                child: Text(
                  rangeError ??
                      (_isFull
                          ? 'Làm toàn bộ ${section.label}.'
                          : 'Chỉ làm câu $_from–$_to. Chọn đề bên dưới để bắt đầu.'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: rangeError == null ? null : tokens.wrong,
                  ),
                ),
              ),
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
                  final available = [
                    for (final test in tests)
                      if (!test.statusFor(section).isEmpty) test,
                  ];
                  if (available.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'Chưa có đề nào cho phần này. Dữ liệu đang được nhập.',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final test in available)
                        _ExamTile(
                          test: test,
                          section: section,
                          accent: accent,
                          onTap: rangeError == null
                              ? () => _start(context, test)
                              : null,
                          onLeaderboard: () => _openLeaderboard(context, test),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _start(BuildContext context, ExamTestInfo test) async {
    final status = test.statusFor(section);
    final need = _to - _from + 1;
    if (status.questionCount < need) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Đề chưa đủ dữ liệu'),
          content: Text(
            '${test.title} mới có ${status.questionCount}/$need '
            'câu ở phần ${section.label}. '
            'Bạn sẽ làm các câu hiện có và điểm vẫn tính trên số câu đó.',
          ),
          actions: [
            TextButton(
              onPressed: () => ctx.pop(false),
              child: const Text('Để sau'),
            ),
            FilledButton(
              onPressed: () => ctx.pop(true),
              child: const Text('Vẫn làm'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }

    final router = GoRouter.of(context);
    ref
        .read(sessionControllerProvider.notifier)
        .startExam(
          testId: test.testId,
          section: section,
          qStart: _isFull ? null : _from,
          qEnd: _isFull ? null : _to,
        );
    Navigator.of(context).pop();
    router.push('/practice/${section.parts.first}');
  }

  void _openLeaderboard(BuildContext context, ExamTestInfo test) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push('/leaderboard/${test.testId}/${section.name}');
  }
}

class _ExamTile extends ConsumerWidget {
  const _ExamTile({
    required this.test,
    required this.section,
    required this.accent,
    required this.onTap,
    required this.onLeaderboard,
  });

  final ExamTestInfo test;
  final ExamSection section;
  final Color accent;
  final VoidCallback? onTap;
  final VoidCallback onLeaderboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = test.statusFor(section);
    final complete = status.isComplete(section);
    final tokens = context.tokens;
    final key = OfflinePackKey(test.testId, section);
    // Watch the changes stream so a finished download rebuilds the tile.
    ref.watch(offlinePackChangesProvider);
    final pack = ref.watch(offlinePackRepositoryProvider).packFor(key);
    final download = ref.watch(offlineDownloadsControllerProvider)[key.id];
    final online = ref.watch(onlineProvider).value ?? true;
    final downloading = download?.downloading ?? false;
    final offlineNote = pack != null
        ? ' · Đã tải offline'
        : (online ? '' : ' · Chưa tải — cần mạng');
    final subtitle = complete
        ? 'Đủ ${status.questionCount} câu thi$offlineNote'
        : 'Mới có ${status.questionCount}/${section.expectedQuestions} câu · '
              'đang nhập dữ liệu$offlineNote';
    final enabled = onTap != null && (online || pack != null);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.14),
          child: FittedBox(
            child: Text(
              test.shortLabel,
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ),
        title: Text(
          test.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Bảng xếp hạng',
              icon: const Icon(Icons.leaderboard_outlined),
              onPressed: onLeaderboard,
            ),
            if (downloading)
              IconButton(
                tooltip: 'Huỷ tải',
                icon: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    value: (download?.totalFiles ?? 0) > 0
                        ? download!.fraction
                        : null,
                  ),
                ),
                onPressed: () => ref
                    .read(offlineDownloadsControllerProvider.notifier)
                    .cancel(key),
              )
            else if (pack != null)
              Tooltip(
                message: 'Đã tải offline',
                child: Icon(Icons.cloud_done, color: tokens.correct),
              )
            else
              IconButton(
                tooltip: online
                    ? 'Tải về để làm offline'
                    : 'Cần kết nối mạng để tải',
                icon: const Icon(Icons.download_for_offline_outlined),
                onPressed: online
                    ? () => ref
                          .read(offlineDownloadsControllerProvider.notifier)
                          .download(key)
                    : null,
              ),
            Icon(
              complete ? Icons.check_circle : Icons.warning_amber_outlined,
              color: complete ? tokens.correct : tokens.reading,
            ),
          ],
        ),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}
