import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import 'app_buttons.dart';

/// Public download-guide site (neutral Firebase hosting site, intentionally
/// free of the production project id so it can live in tracked code).
/// The page detects the visitor's device and shows the right install steps.
const kDownloadGuideUrl = 'https://toeic-practice-guide.web.app';

/// "Chia sẻ app" dialog: QR code linking to the download guide plus copyable
/// URL. Shown from the login screen, the account sheet and the library tab.
Future<void> showShareAppDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const ShareAppDialog(),
  );
}

class ShareAppDialog extends StatelessWidget {
  const ShareAppDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Chia sẻ TOEIC Practice'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Bạn bè quét mã này để mở trang hướng dẫn tải app — '
              'trang tự nhận biết Android, iPhone hay máy tính và chỉ cách cài phù hợp.',
              style: tt.bodySmall?.copyWith(color: tokens.text2),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tokens.border),
                boxShadow: [
                  BoxShadow(
                    color: tokens.primary.withValues(alpha: 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: SizedBox(
                width: 196,
                height: 196,
                child: PrettyQrView.data(
                  data: kDownloadGuideUrl,
                  errorCorrectLevel: QrErrorCorrectLevel.M,
                  decoration: const PrettyQrDecoration(
                    shape: PrettyQrSmoothSymbol(color: Color(0xFF10203A)),
                    quietZone: PrettyQrQuietZone.modules(1),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SelectableText(
              kDownloadGuideUrl,
              textAlign: TextAlign.center,
              style: tt.bodySmall?.copyWith(
                color: tokens.primaryStrong,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SecondaryButton(
                  label: 'Sao chép link',
                  icon: Icons.copy_rounded,
                  compact: true,
                  expand: false,
                  onPressed: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: kDownloadGuideUrl),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Đã sao chép link.')),
                      );
                    }
                  },
                ),
                const SizedBox(width: 10),
                SecondaryButton(
                  label: 'Mở trang',
                  icon: Icons.open_in_new_rounded,
                  compact: true,
                  expand: false,
                  onPressed: () => launchUrl(
                    Uri.parse(kDownloadGuideUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
      ],
    );
  }
}
