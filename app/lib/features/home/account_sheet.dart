import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/app_user.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_mode_controller.dart';
import '../../core/ui/app_buttons.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/keyboard_shortcut_guide.dart';
import '../../core/ui/responsive.dart';

import 'install_guide.dart';
import '../../core/ui/share_app_qr.dart';
import '../exam/exam_setup.dart';

Future<void> showAccountSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: const AccountSheet(),
    ),
  );
}

class AccountSheet extends ConsumerStatefulWidget {
  const AccountSheet({super.key});

  @override
  ConsumerState<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends ConsumerState<AccountSheet> {
  static const _unlockTaps = 10;
  static const _unlockTapGap = Duration(seconds: 2);

  int _taps = 0;
  DateTime? _lastTap;
  late TextEditingController _nameCtrl;
  bool _saving = false;
  bool _nameDirty = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider).value;
    final appUser = ref.read(effectiveAppUserProvider).value;
    _nameCtrl = TextEditingController(
      text: appUser?.displayName ?? user?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _onHiddenUnlockTap() {
    final now = DateTime.now();
    final last = _lastTap;
    _lastTap = now;
    final consecutive = last != null && now.difference(last) <= _unlockTapGap;
    _taps = consecutive ? _taps + 1 : 1;
    if (_taps < _unlockTaps) return;
    _taps = 0;
    ref.read(examsUnlockedProvider.notifier).unlock();
  }

  Future<void> _saveSettings(UserSettings settings) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    try {
      await ref.read(userRepositoryProvider).updateSettings(uid, settings);
    } catch (_) {
      // Offline: keep the local control responsive; the next successful write wins.
    }
  }

  Future<void> _saveName() async {
    final uid = ref.read(authStateProvider).value?.uid;
    final name = _nameCtrl.text.trim();
    if (uid == null || name.isEmpty) return;
    setState(() => _saving = true);
    try {
      await ref.read(authRepositoryProvider).updateDisplayName(name);
      await ref
          .read(userRepositoryProvider)
          .updateProfile(uid, displayName: name);
      if (mounted) setState(() => _nameDirty = false);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa lưu được tên — thử lại khi có mạng.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final user = ref.watch(authStateProvider).value;
    final appUser = ref.watch(effectiveAppUserProvider).value;
    final settings = appUser?.settings ?? const UserSettings();
    final themeMode = ref.watch(themeModeProvider);
    final email = user?.email ?? user?.uid ?? 'Tài khoản';
    final name = (appUser?.displayName ?? user?.displayName ?? '').trim();
    final initial = name.isEmpty ? 'T' : name.characters.first.toUpperCase();
    final showShortcutGuide =
        ref.watch(webPlatformProvider) &&
        MediaQuery.sizeOf(context).width >= 900;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: tokens.primarySoft,
                    child: Text(
                      initial,
                      style: tt.titleLarge?.copyWith(
                        color: tokens.primaryStrong,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? 'Tài khoản' : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _onHiddenUnlockTap,
                          child: Text(
                            email,
                            key: const ValueKey('account-name'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodySmall?.copyWith(color: tokens.text3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(AppIcons.close),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Tên hiển thị', style: tt.labelLarge),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        hintText: 'Tên của bạn',
                      ),
                      onChanged: (_) => setState(() => _nameDirty = true),
                      onSubmitted: (_) => _saveName(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 84,
                    child: PrimaryButton(
                      label: 'Lưu',
                      compact: true,
                      loading: _saving,
                      onPressed: _nameDirty ? _saveName : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Giao diện', style: tt.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('Hệ thống'),
                    icon: Icon(Icons.brightness_auto_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Sáng'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Tối'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                ],
                selected: {themeMode},
                onSelectionChanged: (value) {
                  final mode = value.first;
                  ref.read(themeModeProvider.notifier).setMode(mode);
                  final appMode = switch (mode) {
                    ThemeMode.light => AppThemeMode.light,
                    ThemeMode.dark => AppThemeMode.dark,
                    _ => AppThemeMode.system,
                  };
                  _saveSettings(settings.copyWith(theme: appMode));
                },
              ),
              const SizedBox(height: 18),
              Text('Tốc độ audio mặc định', style: tt.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<double>(
                segments: const [
                  ButtonSegment(value: 0.75, label: Text('0.75×')),
                  ButtonSegment(value: 1.0, label: Text('1×')),
                  ButtonSegment(value: 1.25, label: Text('1.25×')),
                  ButtonSegment(value: 1.5, label: Text('1.5×')),
                ],
                selected: {settings.playbackSpeed},
                onSelectionChanged: (value) => _saveSettings(
                  settings.copyWith(playbackSpeed: value.first),
                ),
              ),
              const SizedBox(height: 18),
              Text('Giải thích mặc định', style: tt.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<ExplanationLang>(
                segments: const [
                  ButtonSegment(
                    value: ExplanationLang.vi,
                    label: Text('Tiếng Việt'),
                  ),
                  ButtonSegment(
                    value: ExplanationLang.en,
                    label: Text('English'),
                  ),
                ],
                selected: {settings.explanationLang},
                onSelectionChanged: (value) => _saveSettings(
                  settings.copyWith(explanationLang: value.first),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hiện tên trên bảng xếp hạng'),
                subtitle: const Text('Tắt để thi thử ẩn danh'),
                value: settings.showOnLeaderboard,
                onChanged: (value) =>
                    _saveSettings(settings.copyWith(showOnLeaderboard: value)),
              ),
              if (showShortcutGuide) ...[
                const SizedBox(height: 8),
                const KeyboardShortcutGuide(),
              ],
              const Divider(height: 26),
              SecondaryButton(
                label: 'Chia sẻ app — mã QR tải',
                icon: Icons.qr_code_2_rounded,
                onPressed: () {
                  Navigator.of(context).pop();
                  showShareAppDialog(context);
                },
              ),
              const SizedBox(height: 10),
              if (kIsWeb) ...[
                SecondaryButton(
                  label: 'Cài lên màn hình chính',
                  icon: AppIcons.home,
                  onPressed: () {
                    Navigator.of(context).pop();
                    showInstallGuide(context);
                  },
                ),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: 'Tải APK Android',
                  icon: AppIcons.offline,
                  onPressed: () => launchUrl(
                    Uri.parse(kDownloadGuideUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SecondaryButton(
                label: 'Đăng xuất',
                icon: AppIcons.logout,
                tone: SecondaryButtonTone.destructive,
                onPressed: () async {
                  Navigator.of(context).pop();
                  await ref.read(authRepositoryProvider).signOut();
                },
              ),
              const SizedBox(height: 12),
              Text(
                'TOEIC Practice · Blue Study',
                textAlign: TextAlign.center,
                style: tt.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
