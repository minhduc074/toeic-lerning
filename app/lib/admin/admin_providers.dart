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

final adminGroupsProvider = StreamProvider<List<QuestionGroup>>((ref) {
  final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
  if (!isAdmin) return Stream.value(const <QuestionGroup>[]);
  return ref.watch(adminRepositoryProvider).watchGroups();
});

final adminReportsProvider = StreamProvider<List<ContentReport>>((ref) {
  final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
  if (!isAdmin) return Stream.value(const <ContentReport>[]);
  return ref.watch(adminRepositoryProvider).watchReports();
});
