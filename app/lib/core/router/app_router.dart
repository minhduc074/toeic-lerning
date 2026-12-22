import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/groups/groups_screen.dart';
import '../../features/groups/group_round_screen.dart';
import '../../features/groups/join_group_screen.dart';
import '../../features/leaderboard/leaderboard_screen.dart';
import '../../features/offline/offline_packs_screen.dart';
import '../../features/practice/practice_screen.dart';
import '../../features/practice/result_screen.dart';
import '../firebase/providers.dart';
import '../models/exam.dart';

const _lockedRoutes = [
  '/practice/',
  '/review/',
  '/result',
  '/leaderboard/',
  '/groups',
  '/offline',
];

/// One router for the app lifetime; auth changes only re-run [redirect]
/// (re-creating the router would drop the current URL, e.g. on web reload).
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.listen(appUserProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      if (authState.isLoading) return null; // splash while auth restores
      final loggedIn = authState.value != null;
      final onLogin = state.matchedLocation == '/login';
      // keep the target so a deep link / reload lands back where it was
      if (!loggedIn && !onLogin) {
        return state.uri.toString() == '/'
            ? '/login'
            : Uri(
                path: '/login',
                queryParameters: {'from': '${state.uri}'},
              ).toString();
      }
      if (loggedIn && onLogin) return state.uri.queryParameters['from'] ?? '/';
      // locked accounts: learning screens are reachable only after unlock
      final appUser = ref.read(appUserProvider);
      final locked = !appUser.isLoading && appUser.value?.examsUnlocked != true;
      if (loggedIn &&
          locked &&
          _lockedRoutes.any(state.matchedLocation.startsWith)) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/',
        builder: (_, state) => HomeScreen(
          setupPart: int.tryParse(state.uri.queryParameters['setup'] ?? ''),
          setupExam: switch (state.uri.queryParameters['exam']) {
            'listening' => ExamSection.listening,
            'reading' => ExamSection.reading,
            _ => null,
          },
        ),
      ),
      GoRoute(path: '/groups', builder: (_, _) => const GroupsScreen()),
      GoRoute(
        path: '/offline',
        builder: (_, _) => const OfflinePacksScreen(),
      ),
      GoRoute(
        path: '/groups/join/:code',
        builder: (_, state) =>
            JoinGroupByCodeScreen(code: state.pathParameters['code']!),
      ),
      GoRoute(
        path: '/groups/:gid',
        builder: (_, state) =>
            GroupDetailScreen(gid: state.pathParameters['gid']!),
      ),
      GoRoute(
        path: '/groups/:gid/rounds/:rid',
        builder: (_, state) => GroupRoundScreen(
          gid: state.pathParameters['gid']!,
          rid: state.pathParameters['rid']!,
        ),
      ),
      GoRoute(
        path: '/practice/:part',
        builder: (_, state) =>
            PracticeScreen(part: int.parse(state.pathParameters['part']!)),
      ),
      GoRoute(
        path: '/review/:part',
        builder: (_, state) => PracticeScreen(
          part: int.parse(state.pathParameters['part']!),
          review: true,
        ),
      ),
      GoRoute(path: '/result', builder: (_, _) => const ResultScreen()),
      GoRoute(
        path: '/leaderboard/:testId/:section',
        builder: (_, state) => LeaderboardScreen(
          testId: state.pathParameters['testId']!,
          section:
              ExamSection.values.asNameMap()[state.pathParameters['section']] ??
              ExamSection.listening,
        ),
      ),
    ],
  );
});
