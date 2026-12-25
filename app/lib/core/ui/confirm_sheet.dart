import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/blue_study_theme.dart';
import 'app_buttons.dart';
import 'app_icons.dart';

/// Confirmation sheet used for destructive or progress-losing actions.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Ở lại',
  IconData icon = AppIcons.warning,
  bool destructive = false,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final tokens = context.tokens;
      final tt = Theme.of(context).textTheme;
      final iconColor = destructive ? tokens.wrong : tokens.warning;
      final iconBg = destructive ? tokens.wrongSoft : tokens.primarySoft;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: destructive
                        ? tokens.wrongBorder
                        : tokens.primaryBorder,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(title, style: tt.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                message,
                style: tt.bodyMedium?.copyWith(color: tokens.text2),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: cancelLabel,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: destructive
                        ? SecondaryButton(
                            label: confirmLabel,
                            tone: SecondaryButtonTone.destructive,
                            onPressed: () => Navigator.of(context).pop(true),
                          )
                        : PrimaryButton(
                            label: confirmLabel,
                            onPressed: () => Navigator.of(context).pop(true),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}
