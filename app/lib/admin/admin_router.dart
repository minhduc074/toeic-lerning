import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/firebase/providers.dart';
import 'access_denied.dart';
import 'admin_login.dart';
import 'admin_providers.dart';
import 'admin_shell.dart';
import 'bank_screen.dart';
import 'dashboard_screen.dart';
import 'editor_screen.dart';
import 'import_review_screen.dart';
import 'reports_screen.dart';

final adminRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.listen(isAdminProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      if (authState.isLoading) return null;
      final loggedIn = authState.value != null;
      final location = state.matchedLocation;

      if (!loggedIn && location != '/login') {
        return state.uri.toString() == '/'
            ? '/login'
            : Uri(
                path: '/login',
                queryParameters: {'from': '${state.uri}'},
              ).toString();
      }
      if (loggedIn && location == '/login') {
        return state.uri.queryParameters['from'] ?? '/';
      }
      if (!loggedIn) return null;

      final adminState = ref.read(isAdminProvider);
      if (adminState.isLoading) return null;
      final isAdmin = adminState.value ?? false;
      if (!isAdmin && location != '/denied') return '/denied';
      if (isAdmin && location == '/denied') return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const AdminLoginScreen()),
      GoRoute(path: '/denied', builder: (_, _) => const AccessDeniedScreen()),
      ShellRoute(
        builder: (_, state, child) =>
            AdminShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
          GoRoute(
            path: '/review',
            builder: (_, state) => ImportReviewScreen(
              key: ValueKey('review-${state.uri.query}'),
              initialTest: state.uri.queryParameters['test'],
              initialGroupId: state.uri.queryParameters['group'],
            ),
          ),
          GoRoute(path: '/bank', builder: (_, _) => const QuestionBankScreen()),
          GoRoute(
            path: '/editor',
            builder: (_, state) => EditorScreen(
              key: ValueKey('editor-${state.uri.query}'),
              groupId: state.uri.queryParameters['id'],
              initialPart: int.tryParse(
                state.uri.queryParameters['part'] ?? '',
              ),
            ),
          ),
          GoRoute(path: '/reports', builder: (_, _) => const ReportsScreen()),
        ],
      ),
    ],
  );
});
