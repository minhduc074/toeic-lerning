import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class KeyboardShortcutGuide extends StatelessWidget {
  const KeyboardShortcutGuide({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          dense: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          leading: Icon(
            Icons.keyboard_outlined,
            size: 19,
            color: tokens.primaryStrong,
          ),
          title: Text('Phím tắt trên web', style: tt.titleSmall),
          subtitle: Text('Màn hình rộng', style: tt.bodySmall),
          children: [
            _ShortcutRow(keys: const ['←', '↑', 'A', 'W'], label: 'Tab trước'),
            _ShortcutRow(keys: const ['→', '↓', 'D', 'S'], label: 'Tab sau'),
            const Divider(height: 18),
            _ShortcutRow(
              keys: const ['1', '2', '3', '4'],
              label: 'Chọn đáp án',
            ),
            _ShortcutRow(keys: const ['A', '←'], label: 'Câu/bài trước'),
            _ShortcutRow(keys: const ['D', '→'], label: 'Câu/bài sau'),
            _ShortcutRow(keys: const ['Space'], label: 'Phát / tạm dừng'),
            _ShortcutRow(
              keys: const ['Ctrl', '← / →'],
              label: 'Tua audio 5 giây',
            ),
            _ShortcutRow(keys: const ['Enter'], label: 'Tiếp theo / Nộp'),
          ],
        ),
      ),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.keys, required this.label});

  final List<String> keys;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final key in keys)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surface2,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: tokens.borderStrong),
                    ),
                    child: Text(
                      key,
                      style: tt.labelSmall?.copyWith(
                        color: tokens.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            textAlign: TextAlign.right,
            style: tt.bodySmall?.copyWith(color: tokens.text2),
          ),
        ],
      ),
    );
  }
}
