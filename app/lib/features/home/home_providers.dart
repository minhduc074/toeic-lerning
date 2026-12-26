import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/progress_repository.dart';
import '../../core/firebase/providers.dart';
import '../../core/models/app_user.dart';
import '../../core/models/part_index.dart';
import '../../core/models/practice_session.dart';
import '../../core/offline/offline_providers.dart';

/// Metadata index of one part. Used by Home/Setup totals and scope pickers.
final partIndexProvider = FutureProvider.family<PartIndex, int>((ref, part) {
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) return const PartIndex(groupIds: []);
  return ref.watch(contentRepositoryProvider).publishedPartIndex(part);
});

/// Approximate question count in a complete official test for each part.
/// P7 is standardized at 54 questions even though passage grouping varies.
const officialQuestionsPerTest = {
  1: 6,
  2: 25,
  3: 39,
  4: 30,
  5: 30,
  6: 16,
  7: 54,
};

int? totalQuestionsForPart(int part, PartIndex? index) {
  if (index == null) return null;
  final testCount = index.byTest.length;
  if (testCount > 0) {
    return (officialQuestionsPerTest[part] ?? 0) * testCount;
  }
  return null;
}

final recentSessionsProvider = FutureProvider<List<PracticeSession>>((
  ref,
) async {
  ref.watch(sessionCompletionVersionProvider);
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) return const [];
  return ref.watch(progressRepositoryProvider).recentSessions(uid, limit: 6);
});

final allRecentSessionsProvider = FutureProvider<List<PracticeSession>>((
  ref,
) async {
  ref.watch(sessionCompletionVersionProvider);
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) return const [];
  return ref.watch(progressRepositoryProvider).recentSessions(uid, limit: 60);
});

final weeklyActivityProvider = FutureProvider<List<ActivityDay>>((ref) async {
  ref.watch(sessionCompletionVersionProvider);
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) return const [];
  return loadActivityDays(ref.watch(progressRepositoryProvider), uid, days: 7);
});

/// Design-lab weekly goal. Kept as a constant until per-user goals exist.
const weeklyQuestionGoal = 100;

int weeklyAnswered(List<ActivityDay> days) =>
    days.fold(0, (sum, day) => sum + day.answered);

/// The activity bucket of [date]'s local calendar day, or null when the week
/// list does not cover it. Week lists are Monday-first, so indexing by
/// position or taking the last entry does not yield "today".
ActivityDay? activityDayOn(List<ActivityDay> days, DateTime date) {
  final key = dayKey(date);
  for (final day in days) {
    if (dayKey(day.date) == key) return day;
  }
  return null;
}

/// Ephemeral exam-scope selection shared by the Practice tab and the setup
/// sheet. Empty means all published exams.
final practiceTabScopeProvider =
    NotifierProvider<PracticeTabScope, Set<String>>(PracticeTabScope.new);

class PracticeTabScope extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void setScope(Set<String> scope) => state = {...scope};

  void toggle(String testId) {
    final next = {...state};
    if (!next.remove(testId)) next.add(testId);
    state = next;
  }
}
