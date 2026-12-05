import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/practice/practice_screen.dart';
import '../../features/practice/result_screen.dart';
import '../firebase/providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      if (authState.isLoading) return null; // splash while auth restores
      final loggedIn = authState.value != null;
      final onLogin = state.matchedLocation == '/login';
      if (!loggedIn && !onLogin) return '/login';
      if (loggedIn && onLogin) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(
          path: '/practice/:part',
          builder: (_, state) =>
              PracticeScreen(part: int.parse(state.pathParameters['part']!))),
      GoRoute(path: '/result', builder: (_, _) => const ResultScreen()),
    ],
  );
});
