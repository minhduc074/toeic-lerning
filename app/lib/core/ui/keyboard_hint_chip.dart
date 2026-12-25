import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_icons.dart';

/// Small keyboard-shortcut hint shown on web practice headers.
class KeyboardHintChip extends StatelessWidget {
  const KeyboardHintChip({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final shortcuts = '1–4 chọn · ←/→ câu · Enter nộp';
    return Tooltip(
      message: shortcuts,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: tokens.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: tokens.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.keyboard, size: 14, color: tokens.text3),
            const SizedBox(width: 5),
            Text(
              'Phím tắt',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: tokens.text2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
