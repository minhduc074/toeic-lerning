import 'package:flutter/material.dart';

/// How to install the web app as a PWA (DESIGN §8.4). Standalone mode keeps
/// Safari storage longer and hides the browser chrome.
Future<void> showInstallGuide(BuildContext context) {
  final text = Theme.of(context).textTheme;
  Widget step(IconData icon, String s) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(s),
  );
  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Cài lên màn hình chính'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('iPhone / iPad (Safari)', style: text.titleSmall),
            step(Icons.ios_share, 'Bấm nút Chia sẻ ở thanh dưới.'),
            step(Icons.add_box_outlined, 'Chọn "Thêm vào MH chính".'),
            step(
              Icons.check_circle_outline,
              'Mở app từ biểu tượng TOEIC vừa tạo.',
            ),
            const SizedBox(height: 12),
            Text('Android (Chrome)', style: text.titleSmall),
            step(Icons.more_vert, 'Bấm menu ⋮ góc trên.'),
            step(
              Icons.install_mobile,
              'Chọn "Cài đặt ứng dụng" / "Thêm vào màn hình chính".',
            ),
            const SizedBox(height: 12),
            Text(
              'Mở dạng app giúp lưu đăng nhập ổn định hơn và nghe audio không bị thanh trình duyệt che.',
              style: text.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Đã hiểu'),
        ),
      ],
    ),
  );
}
