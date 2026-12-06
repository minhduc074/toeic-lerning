import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/firebase/admin_repository.dart';
import '../core/firebase/providers.dart';
import '../core/models/question_group.dart';
import '../core/models/report.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseStorageProvider),
    ref.watch(firebaseAuthProvider),
  ),
);

/// Whether the signed-in user has the `admin: true` custom claim.
/// A cached token is checked first; if false, refresh once because claims are
/// often added after the user has already signed in.
final isAdminProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return false;
  try {
    var token = await user.getIdTokenResult();
    if (token.claims?['admin'] == true) return true;
    token = await user.getIdTokenResult(true);
    return token.claims?['admin'] == true;
  } catch (_) {
    return false;
  }
});

typedef AdminGroupFilter = ({
  int? part,
  GroupStatus? status,
  String? test,
  SourceKind? sourceKind,
  int? difficulty,
  ExplanationStatus? explanationStatus,
});

final adminGroupsProvider = StreamProvider<List<QuestionGroup>>((ref) {
  final isAdmin = ref.watch(isAdminProvider).value ?? false;
  if (!isAdmin) return Stream.value(const <QuestionGroup>[]);
  return ref.watch(adminRepositoryProvider).watchGroups();
});

/// Bank-screen query. Unlike [adminGroupsProvider], this pushes selective
/// equality filters to Firestore so the default bank view stays bounded even
/// when all ten exams/generated content are present.
final adminBankGroupsProvider =
    StreamProvider.family<List<QuestionGroup>, AdminGroupFilter>((ref, filter) {
  final isAdmin = ref.watch(isAdminProvider).value ?? false;
  if (!isAdmin) return Stream.value(const <QuestionGroup>[]);
  return ref.watch(adminRepositoryProvider).watchGroups(
    part: filter.part,
    status: filter.status,
    normalizedTest: filter.test,
    sourceKind: filter.sourceKind,
    difficulty: filter.difficulty,
    explanationStatus: filter.explanationStatus,
  );
});

final adminReportsProvider = StreamProvider<List<ContentReport>>((ref) {
  final isAdmin = ref.watch(isAdminProvider).value ?? false;
  if (!isAdmin) return Stream.value(const <ContentReport>[]);
  return ref.watch(adminRepositoryProvider).watchReports();
});
