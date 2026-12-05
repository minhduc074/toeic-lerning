import 'package:flutter/material.dart';

import '../../core/models/question_group.dart';

/// Renders reading passages (P6/P7). On wide layouts the caller places this
/// side-by-side with the questions; on mobile it sits above them.
class PassageCard extends StatelessWidget {
  const PassageCard({super.key, required this.passage});

  final Passage passage;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(_iconFor(passage.type), size: 16, color: scheme.primary),
            const SizedBox(width: 6),
            Text(
              passage.title?.isNotEmpty == true ? passage.title! : _labelFor(passage.type),
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: scheme.primary),
            ),
          ]),
          const SizedBox(height: 8),
          SelectableText(
            passage.body,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }

  static IconData _iconFor(String type) => switch (type) {
        'e-mail' || 'email' => Icons.mail_outline,
        'article' => Icons.article_outlined,
        'notice' => Icons.campaign_outlined,
        'advertisement' => Icons.storefront_outlined,
        'chat' => Icons.chat_bubble_outline,
        'letter' => Icons.markunread_mailbox_outlined,
        _ => Icons.description_outlined,
      };

  static String _labelFor(String type) => switch (type) {
        'e-mail' || 'email' => 'E-mail',
        'article' => 'Article',
        'notice' => 'Notice',
        'advertisement' => 'Advertisement',
        'chat' => 'Chat',
        'letter' => 'Letter',
        _ => 'Reading text',
      };
}
