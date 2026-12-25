import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/input/keyboard_nav.dart';
import '../../core/models/exam.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/blue_study_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/brand_mark.dart';
import '../../core/ui/responsive.dart';
import '../../core/ui/swipe_navigation_surface.dart';
import '../../core/update/update_checker.dart';
import '../exam/exam_setup.dart';
import '../groups/groups_screen.dart';
import 'account_sheet.dart';
import 'exam_tab.dart';
import 'home_tab.dart';
import 'library_tab.dart';
import 'practice_tab.dart';

final mainTabProvider = NotifierProvider<MainTabController, int>(
  MainTabController.new,
);

class MainTabController extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index.clamp(0, navItems.length - 1).toInt();
}

class MainNavItem {
  const MainNavItem({
    required this.label,
    required this.shortLabel,
    required this.icon,
  });

  final String label;
  final String shortLabel;
  final IconData icon;
}

const navItems = [
  MainNavItem(label: 'Tổng quan', shortLabel: 'Home', icon: AppIcons.home),
  MainNavItem(
    label: 'Làm theo đề',
    shortLabel: 'Làm theo đề',
    icon: AppIcons.target,
  ),
  MainNavItem(
    label: 'Luyện tập',
    shortLabel: 'Luyện tập',
    icon: AppIcons.spark,
  ),
  MainNavItem(label: 'Học nhóm', shortLabel: 'Học nhóm', icon: AppIcons.groups),
  MainNavItem(
    label: 'Thư viện',
    shortLabel: 'Thư viện',
    icon: AppIcons.offline,
  ),
];

/// Root learner shell: mobile floating dock, wide 16:9 sidebar.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, this.setupPart, this.setupExam});

  final int? setupPart;
  final ExamSection? setupExam;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  final Set<int> _visitedTabs = {0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AndroidUpdateChecker.promptIfNeeded(context, ref);
      final part = widget.setupPart;
      if (part != null && part >= 1 && part <= 7) {
        ref.read(mainTabProvider.notifier).select(2);
        // HomeTab owns the setup opening because it is route-query driven.
      }
      final exam = widget.setupExam;
      if (exam != null && ref.read(examsUnlockedProvider)) {
        ref.read(mainTabProvider.notifier).select(1);
        showExamSetup(context, exam);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWideLayout(context);
    final keyboardNav = wide && ref.watch(webPlatformProvider);
    final active = ref.watch(mainTabProvider);
    final unlocked = ref.watch(examsUnlockedProvider);
    _visitedTabs.add(active);

    final content = unlocked
        ? IndexedStack(
            index: active,
            children: [
              if (_visitedTabs.contains(0))
                HomeTab(setupPart: widget.setupPart)
              else
                const SizedBox.shrink(),
              if (_visitedTabs.contains(1))
                const ExamTab()
              else
                const SizedBox.shrink(),
              if (_visitedTabs.contains(2))
                const PracticeTab()
              else
                const SizedBox.shrink(),
              if (_visitedTabs.contains(3))
                const GroupsTabBody()
              else
                const SizedBox.shrink(),
              if (_visitedTabs.contains(4))
                const LibraryTab()
              else
                const SizedBox.shrink(),
            ],
          )
        : const LockedNotice();

    final scaffold = Scaffold(
      backgroundColor: context.tokens.bg,
      body: wide
          ? Row(
              children: [
                const MainSidebar(),
                Expanded(
                  child: Column(
                    children: [
                      const MainHeader(),
                      Expanded(
                        child: SafeArea(
                          top: false,
                          left: false,
                          right: false,
                          child: content,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              children: [
                const MainHeader(),
                Expanded(
                  child: SwipeNavigationSurface(
                    onSwipePrevious: active > 0
                        ? () {
                            HapticFeedback.selectionClick();
                            ref
                                .read(mainTabProvider.notifier)
                                .select(active - 1);
                          }
                        : null,
                    onSwipeNext: active < navItems.length - 1
                        ? () {
                            HapticFeedback.selectionClick();
                            ref
                                .read(mainTabProvider.notifier)
                                .select(active + 1);
                          }
                        : null,
                    child: content,
                  ),
                ),
                FloatingDockNav(
                  active: active,
                  onSelect: (index) {
                    HapticFeedback.selectionClick();
                    ref.read(mainTabProvider.notifier).select(index);
                  },
                ),
              ],
            ),
    );
    return Focus(
      autofocus: keyboardNav,
      onKeyEvent: keyboardNav
          ? (_, event) {
              if (event is! KeyDownEvent) return KeyEventResult.ignored;
              final focus = FocusManager.instance.primaryFocus?.context?.widget;
              if (focus is EditableText) return KeyEventResult.ignored;
              final keyboard = HardwareKeyboard.instance;
              final direction = shellTabDirection(
                event.logicalKey,
                control: keyboard.isControlPressed,
                shift: keyboard.isShiftPressed,
                alt: keyboard.isAltPressed,
                meta: keyboard.isMetaPressed,
              );
              if (direction == null) return KeyEventResult.ignored;
              final current = ref.read(mainTabProvider);
              final next =
                  current + (direction == TabNavDirection.next ? 1 : -1);
              if (next < 0 || next >= navItems.length) {
                return KeyEventResult.handled;
              }
              HapticFeedback.selectionClick();
              ref.read(mainTabProvider.notifier).select(next);
              return KeyEventResult.handled;
            }
          : null,
      child: scaffold,
    );
  }
}

/// Sticky Blue Study header shared by all tabs.
class MainHeader extends ConsumerWidget {
  const MainHeader({super.key});

  static const _weekdays = [
    'Thứ hai',
    'Thứ ba',
    'Thứ tư',
    'Thứ năm',
    'Thứ sáu',
    'Thứ bảy',
    'Chủ nhật',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final now = DateTime.now();
    final user = ref.watch(authStateProvider).value;
    final appUser = ref.watch(effectiveAppUserProvider).value;
    final stats = appUser?.stats;
    final streak = stats?.currentStreak(now) ?? 0;
    final name = (appUser?.displayName ?? user?.displayName ?? '').trim();
    final firstName = name.isEmpty ? 'bạn' : name.split(RegExp(r'\s+')).last;
    final initial = name.isEmpty ? 'T' : name.characters.first.toUpperCase();
    final wide = isWideLayout(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        wide ? 24 : 16,
        10 + MediaQuery.paddingOf(context).top * (wide ? 0.35 : 0.75),
        wide ? 24 : 16,
        10,
      ),
      decoration: BoxDecoration(
        color: tokens.bg.withValues(alpha: 0.88),
        border: Border(
          bottom: BorderSide(color: tokens.border.withValues(alpha: 0.55)),
        ),
      ),
      child: Row(
        children: [
          if (!wide) ...[const BrandMark(size: 36), const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${_weekdays[now.weekday - 1]} · ${now.day}/${now.month}',
                  style: tt.labelSmall?.copyWith(
                    color: tokens.primaryStrong,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Chào $firstName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.headlineSmall?.copyWith(letterSpacing: -0.2),
                ),
              ],
            ),
          ),
          if (streak > 0) ...[
            MetaPillLike(
              icon: AppIcons.streak,
              label: '$streak ngày',
              color: const Color(0xFFEA580C),
            ),
            const SizedBox(width: 8),
          ],
          InkWell(
            key: const ValueKey('account-avatar'),
            borderRadius: BorderRadius.circular(999),
            onTap: () => showAccountSheet(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tokens.primarySoft,
                shape: BoxShape.circle,
                border: Border.all(color: tokens.primaryBorder),
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: tt.titleSmall?.copyWith(color: tokens.primaryStrong),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MetaPillLike extends StatelessWidget {
  const MetaPillLike({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tokens.text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Mobile floating dock with the animated circular active badge.
class FloatingDockNav extends StatefulWidget {
  const FloatingDockNav({
    super.key,
    required this.active,
    required this.onSelect,
  });

  final int active;
  final ValueChanged<int> onSelect;

  @override
  State<FloatingDockNav> createState() => _FloatingDockNavState();
}

class _FloatingDockNavState extends State<FloatingDockNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _from = widget.active.toDouble();
  late double _target = widget.active.toDouble();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.panel,
      value: 1,
    );
  }

  @override
  void didUpdateWidget(FloatingDockNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    _from = _value;
    _target = widget.active.toDouble();
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _value {
    final t = AppMotion.easeSpring.transform(_controller.value);
    return _from + (_target - _from) * t;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final reduced = AppMotion.reduced(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 22, 12, 8 + bottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = constraints.maxWidth / navItems.length;
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final animatedActive = reduced ? _target : _value;
              final x = slot * (animatedActive + 0.5);
              return SizedBox(
                height: 66,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: tokens.border),
                          boxShadow: AppShadows.md(context),
                        ),
                      ),
                    ),
                    // Halo uses the page background to create the circular notch
                    // visually, matching the design-lab dock.
                    Positioned(
                      left: x - 34,
                      top: -23,
                      child: IgnorePointer(
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: tokens.bg,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: x - 23,
                      top: -21,
                      child: IgnorePointer(
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: tokens.primary, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: tokens.primary.withValues(alpha: 0.36),
                                blurRadius: 18,
                                spreadRadius: -6,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: AnimatedSwitcher(
                            duration: reduced ? Duration.zero : AppMotion.fast,
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(
                                  scale: animation,
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                                ),
                            child: Icon(
                              navItems[widget.active].icon,
                              key: ValueKey(widget.active),
                              color: tokens.primaryStrong,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Row(
                        children: [
                          for (var i = 0; i < navItems.length; i++)
                            Expanded(
                              child: _DockItem(
                                index: i,
                                active: widget.active,
                                onSelect: widget.onSelect,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.index,
    required this.active,
    required this.onSelect,
  });

  final int index;
  final int active;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final item = navItems[index];
    final selected = index == active;
    final itemMotion = AppMotion.duration(context, AppMotion.fast);
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => onSelect(index),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Expanded(
                child: AnimatedOpacity(
                  opacity: selected ? 0 : 1,
                  duration: itemMotion,
                  child: AnimatedScale(
                    scale: selected ? 0.6 : 1,
                    duration: itemMotion,
                    child: Icon(
                      item.icon,
                      size: 22,
                      color: selected ? tokens.text : tokens.text3,
                    ),
                  ),
                ),
              ),
              AnimatedDefaultTextStyle(
                duration: itemMotion,
                style: Theme.of(context).textTheme.labelSmall!.copyWith(
                  fontSize: 9.8,
                  color: selected ? tokens.text : tokens.text3,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                child: Text(
                  item.shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MainSidebar extends ConsumerWidget {
  const MainSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final active = ref.watch(mainTabProvider);
    final user = ref.watch(authStateProvider).value;
    final appUser = ref.watch(effectiveAppUserProvider).value;
    final stats = appUser?.stats;
    final streak = stats?.currentStreak(DateTime.now()) ?? 0;
    final packs = ref.watch(installedOfflinePacksProvider);
    final name = (appUser?.displayName ?? user?.displayName ?? '').trim();
    final initial = name.isEmpty ? 'T' : name.characters.first.toUpperCase();

    return Container(
      width: 236,
      decoration: BoxDecoration(
        color: tokens.bgElevated,
        border: Border(right: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compactHeight = constraints.maxHeight < 520;
            final nav = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!compactHeight) _SideLabel('Học tập'),
                for (var i = 0; i < 4; i++)
                  _SideLink(
                    item: navItems[i],
                    active: active == i,
                    compact: compactHeight,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ref.read(mainTabProvider.notifier).select(i);
                    },
                  ),
                SizedBox(height: compactHeight ? 2 : 10),
                if (!compactHeight) _SideLabel('Thư viện'),
                _SideLink(
                  item: navItems[4],
                  active: active == 4,
                  compact: compactHeight,
                  count: packs.isEmpty ? null : packs.length,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ref.read(mainTabProvider.notifier).select(4);
                  },
                ),
              ],
            );
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                compactHeight ? 10 : 18,
                16,
                compactHeight ? 10 : 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (compactHeight)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: BrandMark(size: 28),
                    )
                  else
                    const Row(
                      children: [
                        BrandMark(size: 36),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TOEIC Practice',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Blue Study',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  SizedBox(height: compactHeight ? 6 : 18),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: compactHeight
                          ? null
                          : const NeverScrollableScrollPhysics(),
                      child: nav,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showAccountSheet(context),
                    child: Container(
                      padding: EdgeInsets.all(compactHeight ? 7 : 9),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: tokens.primarySoft,
                            child: Text(
                              initial,
                              style: TextStyle(
                                color: tokens.primaryStrong,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name.isEmpty ? 'Tài khoản' : name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                Text(
                                  streak > 0
                                      ? 'Chuỗi $streak ngày'
                                      : (user?.email ?? ''),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          Icon(AppIcons.next, size: 18, color: tokens.text3),
                        ],
                      ),
                    ),
                  ),
                  if (!compactHeight) ...[
                    const SizedBox(height: 8),
                    Text(
                      'TOEIC Practice v1.8.2',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SideLabel extends StatelessWidget {
  const _SideLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(11, 0, 11, 6),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.tokens.text3,
          letterSpacing: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SideLink extends StatelessWidget {
  const _SideLink({
    required this.item,
    required this.active,
    required this.onTap,
    this.count,
    this.compact = false,
  });

  final MainNavItem item;
  final bool active;
  final VoidCallback onTap;
  final int? count;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = active ? tokens.primaryStrong : tokens.text2;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: EdgeInsets.symmetric(
            horizontal: 11,
            vertical: compact ? 7 : 10,
          ),
          decoration: BoxDecoration(
            color: active ? tokens.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(item.icon, size: 21, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (count != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Text(
                    '$count',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown instead of learning content until the account is unlocked.
class LockedNotice extends StatelessWidget {
  const LockedNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Center(
      child: AppCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, size: 42, color: tokens.text3),
            const SizedBox(height: 12),
            Text(
              'Chưa có dữ liệu',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Dữ liệu đang được nhập — quay lại sau nhé.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
