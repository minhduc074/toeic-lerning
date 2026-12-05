import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/firebase/providers.dart';
import 'admin_providers.dart';

class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.child});

  final Widget child;

  static const _paths = ['/', '/review', '/bank', '/reports'];

  int _selectedIndex(String location) {
    if (location.startsWith('/review')) return 1;
    if (location.startsWith('/bank') || location.startsWith('/editor')) {
      return 2;
    }
    if (location.startsWith('/reports')) return 3;
    return 0;
  }

  void _go(BuildContext context, int index) => context.go(_paths[index]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminState = ref.watch(isAdminProvider);
    final user = ref.watch(authStateProvider).value;
    if (adminState.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (adminState.valueOrNull != true) {
      // The router redirects to /denied; this avoids flashing privileged UI.
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final location = GoRouterState.of(context).uri.path;
    final selected = _selectedIndex(location);
    const destinations = [
      (Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
      (Icons.fact_check_outlined, Icons.fact_check, 'Import review'),
      (Icons.inventory_2_outlined, Icons.inventory_2, 'Question bank'),
      (Icons.flag_outlined, Icons.flag, 'Reports'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        return Scaffold(
          appBar: AppBar(
            title: const Text('TOEIC Admin'),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.account_circle_outlined),
                onSelected: (v) {
                  if (v == 'signout') {
                    ref.read(authRepositoryProvider).signOut();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    enabled: false,
                    child: Text(
                      user?.email ?? user?.uid ?? '',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'signout',
                    child: Text('Đăng xuất'),
                  ),
                ],
              ),
            ],
          ),
          body: wide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: selected,
                      onDestinationSelected: (i) => _go(context, i),
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (final d in destinations)
                          NavigationRailDestination(
                            icon: Icon(d.$1),
                            selectedIcon: Icon(d.$2),
                            label: Text(d.$3),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: child),
                  ],
                )
              : child,
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: selected,
                  onDestinationSelected: (i) => _go(context, i),
                  destinations: [
                    for (final d in destinations)
                      NavigationDestination(
                        icon: Icon(d.$1),
                        selectedIcon: Icon(d.$2),
                        label: d.$3,
                      ),
                  ],
                ),
        );
      },
    );
  }
}
