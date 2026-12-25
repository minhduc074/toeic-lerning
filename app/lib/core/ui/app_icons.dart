import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Central icon vocabulary for the learner app. Material rounded icons are the
/// closest bundled match for the lucide-style glyphs in the design lab.
abstract final class AppIcons {
  static const home = Icons.home_rounded;
  static const exam = Icons.assignment_rounded;
  static const practice = Icons.school_rounded;
  static const groups = Icons.groups_rounded;
  static const library = Icons.folder_copy_rounded;
  static const leaderboard = Icons.emoji_events_rounded;
  static const offline = Icons.download_for_offline_rounded;
  static const search = Icons.search_rounded;
  static const settings = Icons.settings_rounded;
  static const user = Icons.person_rounded;
  static const logout = Icons.logout_rounded;
  static const close = Icons.close_rounded;
  static const back = Icons.arrow_back_rounded;
  static const next = Icons.chevron_right_rounded;
  static const previous = Icons.chevron_left_rounded;
  static const chevronDown = Icons.keyboard_arrow_down_rounded;
  static const check = Icons.check_rounded;
  static const warning = Icons.warning_amber_rounded;
  static const error = Icons.error_outline_rounded;
  static const info = Icons.info_outline_rounded;
  static const play = Icons.play_arrow_rounded;
  static const pause = Icons.pause_rounded;
  static const volume = Icons.volume_up_rounded;
  static const speed = Icons.speed_rounded;
  static const timer = Icons.timer_outlined;
  static const calendar = Icons.calendar_today_rounded;
  static const streak = Icons.local_fire_department_rounded;
  static const target = Icons.track_changes_rounded;
  static const audio = Icons.headphones_rounded;
  static const reading = Icons.menu_book_rounded;
  static const image = Icons.image_outlined;
  static const transcript = Icons.article_outlined;
  static const translate = Icons.translate_rounded;
  static const explain = Icons.lightbulb_outline_rounded;
  static const vocab = Icons.abc_rounded;
  static const report = Icons.flag_outlined;
  static const shuffle = Icons.shuffle_rounded;
  static const testMode = Icons.fact_check_outlined;
  static const practiceMode = Icons.lightbulb_outline_rounded;
  static const examMode = Icons.workspace_premium_outlined;
  static const upload = Icons.upload_rounded;
  static const delete = Icons.delete_outline_rounded;
  static const refresh = Icons.refresh_rounded;
  static const history = Icons.history_rounded;
  static const keyboard = Icons.keyboard_rounded;
  static const eye = Icons.visibility_outlined;
  static const eyeOff = Icons.visibility_off_outlined;
  static const mail = Icons.mail_outline_rounded;
  static const lock = Icons.lock_outline_rounded;
  static const google = Icons.g_mobiledata_rounded;
  static const zoomIn = Icons.zoom_in_rounded;
  static const openFull = Icons.open_in_full_rounded;
  static const expand = Icons.open_in_full_rounded;
  static const rotate = Icons.screen_rotation_rounded;
  static const bookmark = Icons.bookmark_border_rounded;
  static const crown = Icons.workspace_premium_rounded;
  static const spark = Icons.auto_awesome_rounded;
}

/// Compact multicolor Google mark without adding an asset dependency.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _GoogleLogoPainter());
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.20;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    void arc(Color color, double startDeg, double sweepDeg) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        rect,
        startDeg * math.pi / 180,
        sweepDeg * math.pi / 180,
        false,
        paint,
      );
    }

    // Approximate Google G: blue right/bottom, red upper-left, yellow lower-left,
    // green lower-right, plus the blue horizontal bar.
    arc(const Color(0xFFEA4335), 135, 105);
    arc(const Color(0xFFFBBC05), 240, 62);
    arc(const Color(0xFF34A853), 302, 62);
    arc(const Color(0xFF4285F4), 4, 111);
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final centerY = size.height / 2;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.48,
        centerY - stroke / 2,
        size.width * 0.42,
        stroke,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
