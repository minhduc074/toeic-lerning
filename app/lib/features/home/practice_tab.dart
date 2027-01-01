import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/app_user.dart';
import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/horizontal_scroll_area.dart';
import '../../core/ui/part_accent.dart';
import '../../core/ui/responsive.dart';
import '../exam/exam_setup.dart';
import '../practice/setup_sheet.dart';
import 'exam_tab.dart';
import 'home_providers.dart';

class PartInfo {
  const PartInfo(this.no, this.name, this.desc);

  final int no;
  final String name;
  final String desc;
}

const practiceParts = [
  PartInfo(1, 'Photographs', 'Nghe mô tả ảnh'),
  PartInfo(2, 'Question–Response', 'Nghe hỏi–đáp'),
  PartInfo(3, 'Conversations', 'Nghe hội thoại'),
  PartInfo(4, 'Talks', 'Nghe bài nói'),
  PartInfo(5, 'Incomplete Sentences', 'Điền từ vào câu'),
  PartInfo(6, 'Text Completion', 'Điền vào đoạn văn'),
  PartInfo(7, 'Reading', 'Đọc hiểu · đoạn đơn, đôi và ba'),
];

/// “Luyện tập” tab with exam-scope chips and seven part cards.
class PracticeTab extends ConsumerWidget {
  const PracticeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final catalog =
        ref.watch(examCatalogProvider).value ?? const <ExamTestInfo>[];
    final appUser = ref.watch(effectiveAppUserProvider).value;
    final scope = ref.watch(practiceTabScopeProvider);
    final totalWrong = appUser?.stats.totalWrong ?? 0;
    final scopeChips = [
      ScopeChip(
        label: 'Tất cả đề',
        selected: scope.isEmpty,
        onTap: () =>
            ref.read(practiceTabScopeProvider.notifier).setScope(const {}),
      ),
      for (final test in catalog)
        ScopeChip(
          label: examTestShortLabel(test.testId),
          selected: scope.contains(test.testId),
          onTap: () =>
              ref.read(practiceTabScopeProvider.notifier).toggle(test.testId),
        ),
    ];

    return ContentMaxWidth(
      maxWidth: 1040,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 24),
        children: [
          const PanelIntro(
            title: 'Luyện theo Part',
            subtitle:
                'Chọn Part để bắt đầu phiên ngẫu nhiên. Có thể giới hạn phạm vi đề ngay tại đây.',
          ),
          const SizedBox(height: 14),
          HorizontalScrollArea(
            height: 40,
            builder: (controller) => ListView(
              controller: controller,
              scrollDirection: Axis.horizontal,
              children: scopeChips,
            ),
          ),
          const SizedBox(height: 16),
          SectionLine(
            title: 'Listening',
            color: tokens.listening,
            trailing: '4 part',
          ),
          const SizedBox(height: 8),
          PartGrid(parts: practiceParts.where((p) => p.no <= 4).toList()),
          const SizedBox(height: 18),
          SectionLine(
            title: 'Reading',
            color: tokens.reading,
            trailing: '3 part',
          ),
          const SizedBox(height: 8),
          PartGrid(
            parts: practiceParts.where((p) => p.no >= 5).toList(),
            reading: true,
          ),
          const SizedBox(height: 14),
          const AttemptedReviewCard(),
          if (totalWrong > 0) ...[
            const SizedBox(height: 10),
            WrongReviewCard(totalWrong: totalWrong, appUser: appUser!),
          ],
        ],
      ),
    );
  }
}

class ScopeChip extends StatelessWidget {
  const ScopeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? tokens.primarySoft : tokens.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? tokens.primaryBorder : tokens.border,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? tokens.primaryStrong : tokens.text2,
            ),
          ),
        ),
      ),
    );
  }
}

class PartGrid extends StatelessWidget {
  const PartGrid({super.key, required this.parts, this.reading = false});

  final List<PartInfo> parts;
  final bool reading;

  @override
  Widget build(BuildContext context) {
    final wide = isWideLayout(context);
    final perRow = wide ? (reading ? 3 : 4) : 2;
    return Column(
      children: [
        for (var i = 0; i < parts.length; i += perRow)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < perRow; j++) ...[
                    Expanded(
                      child: i + j < parts.length
                          ? PartPracticeCard(part: parts[i + j])
                          : const SizedBox.shrink(),
                    ),
                    if (j != perRow - 1) const SizedBox(width: 10),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class PartPracticeCard extends ConsumerWidget {
  const PartPracticeCard({super.key, required this.part});

  final PartInfo part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final colors = partAccentColors(context, part.no);
    final stats = ref
        .watch(effectiveAppUserProvider)
        .value
        ?.stats
        .forPart(part.no);
    final answered = stats?.answered ?? 0;
    final index = ref.watch(partIndexProvider(part.no)).value;
    final total = totalQuestionsForPart(part.no, index);
    final unit = partUnitLabel(part.no);
    final bankUnits = index?.groupIds.length;
    final progressText = unit == 'câu'
        ? total == null
              ? 'Đã làm $answered câu'
              : 'Đã làm $answered/$total câu'
        : bankUnits == null
        ? 'Đã làm $answered câu'
        : '$bankUnits $unit · đã làm $answered câu';
    final percent = total != null && total > 0
        ? (answered / total).clamp(0.0, 1.0).toDouble()
        : (stats?.accuracy ?? 0);
    final scope = ref.watch(practiceTabScopeProvider);

    return FadeSlideIn(
      delay: Duration(milliseconds: 30 * part.no),
      child: AppCard(
        onTap: () => showSessionSetup(
          context,
          part.no,
          initialScope: scope,
          onScopeChanged: (next) =>
              ref.read(practiceTabScopeProvider.notifier).setScope(next),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.soft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: colors.border),
                  ),
                  child: Text(
                    'P${part.no}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${(percent * 100).round()}%',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              part.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 2),
            Text(
              part.desc,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Spacer(),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: percent,
                minHeight: 6,
                backgroundColor: tokens.surface3,
                color: colors.accent,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: Text(
                    progressText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                Text(
                  '${(percent * 100).round()}%',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<int?> showPracticePartPicker({
  required BuildContext context,
  required Iterable<PartInfo> parts,
  String? Function(PartInfo part)? trailingText,
}) {
  final tokens = context.tokens;
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in parts)
              ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: partAccentColors(ctx, p.no).soft,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'P${p.no}',
                    style: TextStyle(
                      color: partAccentColors(ctx, p.no).accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                title: Text(p.name),
                trailing: trailingText == null
                    ? null
                    : Text(
                        trailingText(p) ?? '',
                        style: TextStyle(color: tokens.text3),
                      ),
                onTap: () => Navigator.of(ctx).pop(p.no),
              ),
          ],
        ),
      ),
    ),
  );
}

class AttemptedReviewCard extends ConsumerWidget {
  const AttemptedReviewCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return FadeSlideIn(
      delay: const Duration(milliseconds: 160),
      child: AppCard(
        onTap: () => _pickAttemptedPart(context, ref),
        child: Row(
          children: [
            AppIconTile(
              icon: AppIcons.history,
              color: tokens.primaryStrong,
              background: tokens.primarySoft,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ôn câu đã làm',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Làm lại ngẫu nhiên cả câu đúng lẫn sai',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(AppIcons.next, color: tokens.text3),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAttemptedPart(BuildContext context, WidgetRef ref) async {
    final initialScope = ref.read(practiceTabScopeProvider);
    final scopeController = ref.read(practiceTabScopeProvider.notifier);
    final part = await showPracticePartPicker(
      context: context,
      parts: practiceParts,
    );
    if (part != null && context.mounted) {
      showSessionSetup(
        context,
        part,
        source: SessionSource.attempted,
        initialScope: initialScope,
        onScopeChanged: scopeController.setScope,
      );
    }
  }
}

class WrongReviewCard extends ConsumerWidget {
  const WrongReviewCard({
    super.key,
    required this.totalWrong,
    required this.appUser,
  });

  final int totalWrong;
  final AppUser appUser;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return FadeSlideIn(
      delay: const Duration(milliseconds: 180),
      child: AppCard(
        onTap: () => _pickWrongPart(context, ref),
        child: Row(
          children: [
            AppIconTile(
              icon: Icons.replay_rounded,
              color: tokens.wrong,
              background: tokens.wrongSoft,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ôn câu sai',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$totalWrong câu đã làm sai · làm đúng sẽ được gỡ',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(AppIcons.next, color: tokens.text3),
          ],
        ),
      ),
    );
  }

  Future<void> _pickWrongPart(BuildContext context, WidgetRef ref) async {
    final initialScope = ref.read(practiceTabScopeProvider);
    final scopeController = ref.read(practiceTabScopeProvider.notifier);
    final part = await showPracticePartPicker(
      context: context,
      parts: practiceParts.where(
        (p) => (appUser.stats.forPart(p.no)?.wrong ?? 0) > 0,
      ),
      trailingText: (p) => '${appUser.stats.forPart(p.no)?.wrong ?? 0} câu sai',
    );
    if (part != null && context.mounted) {
      showSessionSetup(
        context,
        part,
        source: SessionSource.wrong,
        initialScope: initialScope,
        onScopeChanged: scopeController.setScope,
      );
    }
  }
}
