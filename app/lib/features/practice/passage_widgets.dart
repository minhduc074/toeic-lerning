import 'package:flutter/material.dart';

import '../../core/models/question_group.dart';
import '../../core/theme/app_theme.dart';

/// A piece of passage / sentence text: plain text or a numbered blank.
sealed class TextPiece {
  const TextPiece();
}

class PlainPiece extends TextPiece {
  const PlainPiece(this.text);
  final String text;
}

class BlankPiece extends TextPiece {
  const BlankPiece(this.qno);
  final int qno;
}

// '------', '___', '--131--', '(131)', '[131]'
final _blankRe = RegExp(
  r'[-_‐-―]{2,}\s*\(?(\d{3})\)?\s*[-_‐-―]{2,}|[-_‐-―]{3,}|\((\d{3})\)|\[(\d{3})\]',
);

/// Split [text] into plain runs and blanks for [qnos] (P5: one question,
/// P6: the group's 4). Numbered blanks map to their question; unnumbered
/// dashes take the next question in order. Numbers outside [qnos] are text.
List<TextPiece> parseBlanks(String text, List<int> qnos) {
  final pieces = <TextPiece>[];
  var last = 0, next = 0;
  for (final m in _blankRe.allMatches(text)) {
    final n = int.tryParse(m.group(1) ?? m.group(2) ?? m.group(3) ?? '');
    int? qno;
    if (n != null && qnos.contains(n)) {
      qno = n;
      next = qnos.indexOf(n) + 1;
    } else if (n == null && next < qnos.length) {
      qno = qnos[next++];
    }
    if (qno == null) continue;
    if (m.start > last) pieces.add(PlainPiece(text.substring(last, m.start)));
    pieces.add(BlankPiece(qno));
    last = m.end;
  }
  if (last < text.length) pieces.add(PlainPiece(text.substring(last)));
  return pieces;
}

/// Text with blanks rendered by [blank] (a chip showing number / answer).
class BlankText extends StatelessWidget {
  const BlankText({
    super.key,
    required this.text,
    required this.qnos,
    required this.blank,
    this.style,
  });

  final String text;
  final List<int> qnos;
  final Widget Function(int qno) blank;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final pieces = parseBlanks(text, qnos);
    if (pieces.every((p) => p is PlainPiece)) {
      return SelectableText(text, style: style);
    }
    return Text.rich(
      TextSpan(
        children: [
          for (final p in pieces)
            switch (p) {
              PlainPiece(:final text) => TextSpan(text: text),
              BlankPiece(:final qno) => WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: blank(qno),
              ),
            },
        ],
      ),
      style: style,
    );
  }
}

/// Renders reading passages (P6/P7). On wide layouts the caller places this
/// side-by-side with the questions; on mobile it sits above them.
class PassageCard extends StatelessWidget {
  const PassageCard({
    super.key,
    required this.passage,
    this.qnos = const [],
    this.blank,
  });

  final Passage passage;

  /// P6: question numbers whose blanks live in this passage.
  final List<int> qnos;
  final Widget Function(int qno)? blank;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final style = Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(fontSize: 15.5, height: 1.68);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border.all(color: tokens.border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: tokens.text.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_iconFor(passage.type), size: 16, color: scheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  passage.title?.isNotEmpty == true
                      ? passage.title!
                      : _labelFor(passage.type),
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: scheme.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          blank == null
              ? SelectableText(passage.body, style: style)
              : BlankText(
                  text: passage.body,
                  qnos: qnos,
                  blank: blank!,
                  style: style,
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
