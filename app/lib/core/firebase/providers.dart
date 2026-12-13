import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_repository.dart';
import 'group_repository.dart';
import '../models/app_user.dart';
import '../models/question_stats.dart';
import 'leaderboard_repository.dart';
import 'progress_repository.dart';
import 'question_stats_repository.dart';
import 'report_repository.dart';
import 'study_group_repository.dart';
import 'user_repository.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (_) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (_) => FirebaseFirestore.instance,
);

final firebaseStorageProvider = Provider<FirebaseStorage>(
  (_) => FirebaseStorage.instance,
);

/// Current signed-in user, `null` when signed out. Anonymous sessions do not
/// count as signed in: they cannot read content and must use a real account.
final authStateProvider = StreamProvider<User?>(
  (ref) => ref
      .watch(firebaseAuthProvider)
      .authStateChanges()
      .map((user) => user?.isAnonymous == true ? null : user),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(firebaseAuthProvider)),
);

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(ref.watch(firestoreProvider)),
);

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  final repository = GroupRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseStorageProvider),
  );
  ref.onDispose(() {
    repository.dispose();
  });
  return repository;
});

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository(ref.watch(firestoreProvider)),
);

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(ref.watch(firestoreProvider)),
);

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => LeaderboardRepository(ref.watch(firestoreProvider)),
);

final questionStatsRepositoryProvider = Provider<QuestionStatsRepository>(
  (ref) => QuestionStatsRepository(ref.watch(firestoreProvider)),
);

final studyGroupRepositoryProvider = Provider<StudyGroupRepository>(
  (ref) => StudyGroupRepository(ref.watch(firestoreProvider)),
);

/// Difficulty stats for the given `groupId#no` keys. [keys] is a comma-joined
/// list so the family argument stays a plain String.
final questionStatsProvider = FutureProvider.autoDispose
    .family<Map<String, QuestionStat>, String>((ref, keys) {
      if (keys.isEmpty) return const {};
      return ref.watch(questionStatsRepositoryProvider).byKeys(keys.split(','));
    });

/// Live `users/{uid}` doc of the signed-in user (null when signed out).
final appUserProvider = StreamProvider<AppUser?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).watch(user.uid);
});

/// Published group count per part, for "x/y" on Home.
/// Re-runs on sign-in (queries before auth are rejected by rules).
final bankCountsProvider = FutureProvider<Map<int, int>>((ref) async {
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) return const {};
  return ref.watch(groupRepositoryProvider).publishedCounts();
});
