import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/models/leaderboard.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/question_group.dart';
import '../../core/models/question_stats.dart';
import 'media_cache.dart';
import 'session_store.dart';

enum PracticePhase { loading, ready, finished, error }

class PracticeState {
  const PracticeState({
    required this.phase,
    required this.part,
    required this.mode,
    required this.source,
    required this.count,
    this.groups = const [],
    this.groupIndex = 0,
    this.answers = const {},
    this.error,
    this.sessionId = '',
    this.startedAt,
    this.correctCount = 0,
    this.durationSec = 0,
    this.resetSeen = false,
    this.saveFailed = false,
    this.section,
    this.testId,
    this.qStart,
    this.qEnd,
  });

  final PracticePhase phase;
  final int part;
  final SessionMode mode;
  final SessionSource source;
  final int count;
  final List<QuestionGroup> groups;
  final int groupIndex;
  final Map<String, String> answers; // 'groupId#qno' -> chosen letter
  final String? error;
  final String sessionId;
  final DateTime? startedAt;
  final int correctCount;
  final int durationSec;
  final bool resetSeen; // this session starts a new cycle over the bank
  final bool saveFailed;

  /// Non-null for a full exam section (`source == SessionSource.exam`).
  final ExamSection? section;
  final String? testId;

  /// Inclusive question-number range of a partial exam; null = whole section.
  final int? qStart;
  final int? qEnd;

  bool get finished => phase == PracticePhase.finished;
  bool get isTest => mode == SessionMode.test;
  bool get isExam => section != null;
  String? get rangeLabel => qStart == null ? null : 'câu $qStart–$qEnd';

  /// e.g. `T01 · câu 1–49` for exam headers.
  String get examLabel => [examTestShortLabel(testId), ?rangeLabel].join(' · ');

  QuestionGroup? get currentGroup =>
      groupIndex < groups.length ? groups[groupIndex] : null;

  bool get isLastGroup => groupIndex >= groups.length - 1;

  int get totalQuestions =>
      groups.fold(0, (sum, g) => sum + g.questions.length);

  String? answerOf(String groupId, int qno) =>
      answers[SessionController.answerKey(groupId, qno)];

  bool groupAnswered(QuestionGroup g) =>
      g.questions.every((q) => answerOf(g.id, q.no) != null);

  /// Groups (in session order) that have at least one wrong/unanswered question.
  List<QuestionGroup> get wrongGroups => [
    for (final g in groups)
      if (g.questions.any((q) => answerOf(g.id, q.no) != q.answer)) g,
  ];

  PracticeState copyWith({
    PracticePhase? phase,
    List<QuestionGroup>? groups,
    int? groupIndex,
    Map<String, String>? answers,
    String? error,
    String? sessionId,
    DateTime? startedAt,
    int? correctCount,
    int? durationSec,
    bool? resetSeen,
    bool? saveFailed,
    int? count,
    ExamSection? section,
    String? testId,
  }) => PracticeState(
    phase: phase ?? this.phase,
    part: part,
    mode: mode,
    source: source,
    count: count ?? this.count,
    groups: groups ?? this.groups,
    groupIndex: groupIndex ?? this.groupIndex,
    answers: answers ?? this.answers,
    error: error,
    sessionId: sessionId ?? this.sessionId,
    startedAt: startedAt ?? this.startedAt,
    correctCount: correctCount ?? this.correctCount,
    durationSec: durationSec ?? this.durationSec,
    resetSeen: resetSeen ?? this.resetSeen,
    saveFailed: saveFailed ?? this.saveFailed,
    section: section ?? this.section,
    testId: testId ?? this.testId,
    qStart: qStart,
    qEnd: qEnd,
  );
}

/// Picks [count] group ids from [allIds] for a session. See DESIGN §6.
///
/// This id-only variant lets practice start read `meta/partIndex_<part>` and
/// then fetch only the sampled groups, instead of scanning the whole part.
({List<String> pickedIds, bool resetSeen}) pickGroupIds({
  required List<String> allIds,
  required PartProgress progress,
  required int count,
  required SessionSource source,
  Random? random,
}) {
  final rnd = random ?? Random();
  List<String> shuffled(Iterable<String> it) => [...it]..shuffle(rnd);

  switch (source) {
    case SessionSource.wrong:
      final wrongIds = {
        for (final k in progress.wrongQuestionKeys) k.split('#').first,
      };
      return (
        pickedIds: shuffled(
          allIds.where(wrongIds.contains),
        ).take(count).toList(),
        resetSeen: false,
      );
    case SessionSource.mixed:
      return (
        pickedIds: shuffled(allIds).take(count).toList(),
        resetSeen: false,
      );
    case SessionSource.exam:
      return (
        pickedIds: shuffled(allIds).take(count).toList(),
        resetSeen: false,
      );
    case SessionSource.fresh:
      final unseen = shuffled(
        allIds.where((id) => !progress.seenGroupIds.contains(id)),
      );
      if (unseen.length >= count) {
        return (pickedIds: unseen.take(count).toList(), resetSeen: false);
      }
      final seen = shuffled(allIds.where(progress.seenGroupIds.contains));
      return (
        pickedIds: [...unseen, ...seen].take(count).toList(),
        resetSeen: true,
      );
  }
}

/// Object-level compatibility wrapper around [pickGroupIds] for tests and
/// non-hot-path callers.
({List<QuestionGroup> picked, bool resetSeen}) pickGroups({
  required List<QuestionGroup> all,
  required PartProgress progress,
  required int count,
  required SessionSource source,
  Random? random,
}) {
  final byId = {for (final g in all) g.id: g};
  final r = pickGroupIds(
    allIds: [for (final g in all) g.id],
    progress: progress,
    count: count,
    source: source,
    random: random,
  );
  return (
    picked: [
      for (final id in r.pickedIds)
        if (byId[id] case final g?) g,
    ],
    resetSeen: r.resetSeen,
  );
}

/// Scores [groups] against [answers], grouped by the part of each group.
/// Unanswered questions count as wrong, matching test-mode semantics.
Map<int, PartOutcome> outcomesByPart(
  List<QuestionGroup> groups,
  Map<String, String> answers,
) {
  final groupIds = <int, List<String>>{};
  final correct = <int, int>{};
  final total = <int, int>{};
  final wrongKeys = <int, Set<String>>{};
  final correctKeys = <int, Set<String>>{};

  for (final g in groups) {
    groupIds.putIfAbsent(g.part, () => []).add(g.id);
    for (final q in g.questions) {
      final key = SessionController.answerKey(g.id, q.no);
      total[g.part] = (total[g.part] ?? 0) + 1;
      if (answers[key] == q.answer) {
        correct[g.part] = (correct[g.part] ?? 0) + 1;
        correctKeys.putIfAbsent(g.part, () => {}).add(key);
      } else {
        wrongKeys.putIfAbsent(g.part, () => {}).add(key);
      }
    }
  }

  return {
    for (final part in groupIds.keys)
      part: PartOutcome(
        groupIds: groupIds[part]!,
        correct: correct[part] ?? 0,
        total: total[part] ?? 0,
        wrongQuestionKeys: wrongKeys[part] ?? const {},
        correctQuestionKeys: correctKeys[part] ?? const {},
      ),
  };
}

class SessionController extends Notifier<PracticeState?> {
  @override
  PracticeState? build() => null;

  static String answerKey(String groupId, int qno) => '$groupId#$qno';

  /// Start a session. [groups] skips sampling (e.g. "retry wrong" from Result).
  Future<void> start({
    required int part,
    required SessionMode mode,
    required int count,
    SessionSource source = SessionSource.fresh,
    List<QuestionGroup>? groups,
  }) async {
    state = PracticeState(
      phase: PracticePhase.loading,
      part: part,
      mode: mode,
      source: source,
      count: count,
    );
    try {
      var picked = groups;
      var resetSeen = false;
      if (picked == null) {
        final uid = ref.read(authStateProvider).value!.uid;
        final groupRepo = ref.read(groupRepositoryProvider);
        final indexFuture = groupRepo.publishedGroupIds(part);
        final progressFuture = ref
            .read(progressRepositoryProvider)
            .get(uid, part);
        final allIds = await indexFuture;
        if (allIds.isEmpty) {
          _fail(
            'Chưa có câu hỏi nào cho Part $part. '
            'Dữ liệu đang được nhập — quay lại sau nhé.',
          );
          return;
        }
        final progress = await progressFuture;
        final r = pickGroupIds(
          allIds: allIds,
          progress: progress,
          count: count,
          source: source,
        );
        picked = await groupRepo.groupsByIds(r.pickedIds);
        resetSeen = r.resetSeen;
      }
      if (picked.isEmpty) {
        _fail(
          source == SessionSource.wrong
              ? 'Part $part không còn câu sai nào để ôn. Tuyệt!'
              : 'Không tìm thấy câu hỏi phù hợp.',
        );
        return;
      }

      state = state!.copyWith(
        phase: PracticePhase.ready,
        groups: picked,
        answers: const {},
        groupIndex: 0,
        sessionId:
            '${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(1 << 16)}',
        startedAt: DateTime.now(),
        resetSeen: resetSeen,
      );
      _syncMediaPreload();
      await _persist();
      ref.invalidate(pendingSessionProvider);
    } catch (e) {
      _fail('Lỗi tải câu hỏi: $e');
    }
  }

  /// Start a full exam section for one source test, or only questions
  /// [qStart]..[qEnd] of it. Answers stay hidden until the whole session is
  /// submitted, regardless of how many groups it has.
  Future<void> startExam({
    required String testId,
    required ExamSection section,
    int? qStart,
    int? qEnd,
  }) async {
    state = PracticeState(
      phase: PracticePhase.loading,
      part: section.parts.first,
      mode: SessionMode.test,
      source: SessionSource.exam,
      count: 0,
      section: section,
      testId: testId,
      qStart: qStart,
      qEnd: qEnd,
    );
    try {
      final picked = groupsInRange(
        dedupeExamGroups(
          await ref
              .read(groupRepositoryProvider)
              .publishedExamGroups(testId, section),
        ),
        from: qStart,
        to: qEnd,
      );
      if (picked.isEmpty) {
        final range = qStart == null ? '' : 'câu $qStart–$qEnd ';
        _fail(
          'Chưa có dữ liệu ${section.label} ${range}cho ${examTestTitle(testId)}. '
          'Dữ liệu đang được nhập — quay lại sau nhé.',
        );
        return;
      }

      state = state!.copyWith(
        phase: PracticePhase.ready,
        groups: picked,
        count: picked.length,
        answers: const {},
        groupIndex: 0,
        sessionId:
            '${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(1 << 16)}',
        startedAt: DateTime.now(),
        resetSeen: false,
      );
      _syncMediaPreload();
      await _persist();
      ref.invalidate(pendingSessionProvider);
    } catch (e) {
      _fail('Lỗi tải đề: $e');
    }
  }

  void _fail(String msg) =>
      state = state?.copyWith(phase: PracticePhase.error, error: msg);

  void _syncMediaPreload() {
    final s = state;
    if (s == null) return;
    ref
        .read(practiceMediaCacheProvider)
        .preloadGroups(s.groups, currentIndex: s.groupIndex);
  }

  void answer(String groupId, int qno, String letter) {
    final s = state;
    if (s == null || s.phase != PracticePhase.ready) return;
    final key = answerKey(groupId, qno);
    // practice: one attempt (feedback is immediate); test: can change until submit
    if (!s.isTest && s.answers.containsKey(key)) return;
    state = s.copyWith(answers: {...s.answers, key: letter});
    _persist().ignore();
  }

  /// Jump to a group (review / test navigation).
  void goTo(int index) {
    final s = state;
    if (s == null || index < 0 || index >= s.groups.length) return;
    state = s.copyWith(groupIndex: index);
    _syncMediaPreload();
    if (s.phase == PracticePhase.ready) _persist().ignore();
  }

  /// Snapshot for resume (callers mostly fire and forget).
  Future<void> _persist() async {
    final s = state;
    final uid = ref.read(authStateProvider).value?.uid;
    if (s == null || uid == null || s.phase != PracticePhase.ready) return;
    await SessionStore.save(
      PendingSession(
        uid: uid,
        part: s.part,
        mode: s.mode,
        source: s.source,
        groupIds: [for (final g in s.groups) g.id],
        groupIndex: s.groupIndex,
        answers: s.answers,
        sessionId: s.sessionId,
        elapsedSec: DateTime.now().difference(s.startedAt!).inSeconds,
        resetSeen: s.resetSeen,
        section: s.section,
        testId: s.testId,
        qStart: s.qStart,
        qEnd: s.qEnd,
      ),
    );
  }

  Future<void> _clearPending() async {
    await SessionStore.clear();
    ref.invalidate(pendingSessionProvider);
  }

  /// Restore the session saved on this device. False if none / stale.
  Future<bool> resume() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return false;
    final p = await SessionStore.load(uid);
    if (p == null) return false;
    if (p.section != null) {
      // exam sessions need the hidden section unlocked; keep the snapshot
      final unlocked =
          (await ref.read(appUserProvider.future))?.examsUnlocked ?? false;
      if (!unlocked) return false;
    }
    state = PracticeState(
      phase: PracticePhase.loading,
      part: p.part,
      mode: p.mode,
      source: p.source,
      count: p.groupIds.length,
      section: p.section,
      testId: p.testId,
      qStart: p.qStart,
      qEnd: p.qEnd,
    );
    try {
      final groups = groupsInRange(
        await ref.read(groupRepositoryProvider).groupsByIds(p.groupIds),
        from: p.qStart,
        to: p.qEnd,
      );
      if (groups.length != p.groupIds.length) {
        await _clearPending(); // a group was removed from the bank meanwhile
        state = null;
        return false;
      }
      state = state!.copyWith(
        phase: PracticePhase.ready,
        groups: groups,
        groupIndex: p.groupIndex.clamp(0, groups.length - 1),
        answers: p.answers,
        sessionId: p.sessionId,
        startedAt: DateTime.now().subtract(Duration(seconds: p.elapsedSec)),
        resetSeen: p.resetSeen,
      );
      _syncMediaPreload();
      return true;
    } catch (e) {
      _fail('Lỗi tải lại phiên: $e');
      return false;
    }
  }

  /// Advance to the next group, or finish + persist when done.
  Future<void> next() async {
    final s = state;
    if (s == null) return;
    if (!s.isLastGroup) {
      goTo(s.groupIndex + 1);
      return;
    }
    if (!s.finished) await finish();
  }

  Future<void> finish() async {
    final s = state;
    if (s == null || s.phase != PracticePhase.ready) return;

    final outcomes = outcomesByPart(s.groups, s.answers);
    final correct = outcomes.values.fold(0, (sum, o) => sum + o.correct);
    final total = outcomes.values.fold(0, (sum, o) => sum + o.total);
    final partIds = outcomes.keys.toList()..sort();
    final duration = DateTime.now().difference(s.startedAt!).inSeconds;

    state = s.copyWith(
      phase: PracticePhase.finished,
      correctCount: correct,
      durationSec: duration,
      groupIndex: 0,
    );

    final uid = ref.read(authStateProvider).value!.uid;
    final session = PracticeSession(
      id: s.sessionId,
      part: s.part,
      mode: s.mode,
      source: s.source,
      section: s.section?.name,
      testId: s.testId,
      qStart: s.qStart,
      qEnd: s.qEnd,
      parts: partIds,
      groupIds: [for (final g in s.groups) g.id],
      answers: s.answers,
      correct: correct,
      total: total,
      durationSec: duration,
      startedAt: s.startedAt,
    );
    try {
      await ref
          .read(progressRepositoryProvider)
          .saveSession(
            uid: uid,
            session: session,
            outcomes: outcomes,
            resetSeen: s.resetSeen,
          );
      _clearPending().ignore();
    } catch (_) {
      // persistence failure must not block the result screen
      state = state?.copyWith(saveFailed: true);
      return;
    }
    await _recordExtras(uid, session, s.groups, s.answers);
  }

  /// Leaderboard entry and difficulty counters. Best effort: failures here
  /// must not flag the session as unsaved or block the result screen.
  Future<void> _recordExtras(
    String uid,
    PracticeSession session,
    List<QuestionGroup> groups,
    Map<String, String> answers,
  ) async {
    if (isRankableSession(session)) {
      try {
        final profile = ref.read(appUserProvider).value;
        final user = ref.read(authStateProvider).value;
        final showName = profile?.settings.showOnLeaderboard ?? true;
        final section = ExamSection.values.byName(session.section!);
        await ref
            .read(leaderboardRepositoryProvider)
            .submit(
              uid: uid,
              board: leaderboardBoardId(session.testId!, section),
              entry: LeaderboardEntry(
                uid: uid,
                correct: session.correct,
                total: session.total,
                durationSec: session.durationSec,
                sessionId: session.id,
                anonymous: !showName,
                displayName: showName
                    ? (profile?.displayName ?? user?.displayName)
                    : null,
                photoUrl: showName
                    ? (profile?.photoUrl ?? user?.photoURL)
                    : null,
              ),
            );
      } catch (_) {}
    }
    try {
      await ref
          .read(questionStatsRepositoryProvider)
          .record(uid: uid, attempts: firstAttempts(groups, answers));
    } catch (_) {}
    ref.invalidate(questionStatsProvider);
  }

  /// Drop the session (quit / leave result). Also forgets the resume snapshot.
  void reset() {
    if (state?.phase == PracticePhase.ready) _clearPending().ignore();
    state = null;
  }

  /// Forget a pending snapshot without loading it ("Bỏ" on Home).
  Future<void> discardPending() => _clearPending();
}

/// Session saved on this device for the signed-in user, if any.
final pendingSessionProvider = FutureProvider<PendingSession?>((ref) async {
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  return uid == null ? null : SessionStore.load(uid);
});

final sessionControllerProvider =
    NotifierProvider<SessionController, PracticeState?>(SessionController.new);
