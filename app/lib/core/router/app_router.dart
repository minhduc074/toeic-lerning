import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/home/history_screen.dart';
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
import 'page_transitions.dart';

const _lockedRoutes = [
  '/practice/',
  '/review/',
  '/result',
  '/leaderboard/',
  '/groups',
  '/offline',
  '/history',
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
      GoRoute(
        path: '/login',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          child: LoginScreen(
            initialMode: state.uri.queryParameters['mode'] == 'signup'
                ? AuthMode.signup
                : AuthMode.login,
          ),
        ),
      ),
      GoRoute(
        path: '/',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          instant: true,
          child: HomeScreen(
            setupPart: int.tryParse(state.uri.queryParameters['setup'] ?? ''),
            setupExam: switch (state.uri.queryParameters['exam']) {
              'listening' => ExamSection.listening,
              'reading' => ExamSection.reading,
              _ => null,
            },
          ),
        ),
      ),
      GoRoute(
        path: '/history',
        pageBuilder: (_, state) =>
            blueStudyPage(key: state.pageKey, child: const HistoryScreen()),
      ),
      GoRoute(
        path: '/history/:id',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          child: SessionDetailScreen(sessionId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/groups',
        pageBuilder: (_, state) =>
            blueStudyPage(key: state.pageKey, child: const GroupsScreen()),
      ),
      GoRoute(
        path: '/offline',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          child: const OfflinePacksScreen(),
        ),
      ),
      GoRoute(
        path: '/groups/join/:code',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          child: JoinGroupByCodeScreen(code: state.pathParameters['code']!),
        ),
      ),
      GoRoute(
        path: '/groups/:gid',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          child: GroupDetailScreen(gid: state.pathParameters['gid']!),
        ),
      ),
      GoRoute(
        path: '/groups/:gid/rounds/:rid',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          child: GroupRoundScreen(
            gid: state.pathParameters['gid']!,
            rid: state.pathParameters['rid']!,
          ),
        ),
      ),
      GoRoute(
        path: '/practice/:part',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          child: PracticeScreen(part: int.parse(state.pathParameters['part']!)),
        ),
      ),
      GoRoute(
        path: '/review/:part',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          child: PracticeScreen(
            part: int.parse(state.pathParameters['part']!),
            review: true,
          ),
        ),
      ),
      GoRoute(
        path: '/result',
        pageBuilder: (_, state) =>
            blueStudyPage(key: state.pageKey, child: const ResultScreen()),
      ),
      GoRoute(
        path: '/leaderboard/:testId/:section',
        pageBuilder: (_, state) => blueStudyPage(
          key: state.pageKey,
          child: LeaderboardScreen(
            testId: state.pathParameters['testId']!,
            section:
                ExamSection.values
                    .asNameMap()[state.pathParameters['section']] ??
                ExamSection.listening,
          ),
        ),
      ),
    ],
  );
});
