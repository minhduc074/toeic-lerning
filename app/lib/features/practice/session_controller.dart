import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/firebase/study_group_repository.dart';
import '../../core/models/exam.dart';
import '../../core/models/leaderboard.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/question_group.dart';
import '../../core/models/question_stats.dart';
import '../../core/models/study_group.dart';
import '../../core/offline/offline_content_repository.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/offline/offline_sync.dart';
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
    this.savedOffline = false,
    this.section,
    this.testId,
    this.qStart,
    this.qEnd,
    this.studyGroupId,
    this.roundId,
    this.groupAudioRole,
    this.groupAutoAdvance = true,
    this.audioGroupIndex = 0,
    this.audioPositionMs = 0,
    this.audioCompleted = false,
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

  /// Session finished offline and was stored in the local outbox; it will be
  /// synced to Firestore automatically when the network returns.
  final bool savedOffline;

  /// Non-null for a full exam section (`source == SessionSource.exam`).
  final ExamSection? section;
  final String? testId;

  /// Inclusive question-number range of a partial exam; null = whole section.
  final int? qStart;
  final int? qEnd;
  final String? studyGroupId;
  final String? roundId;
  final AudioRole? groupAudioRole;
  final bool groupAutoAdvance;
  final int audioGroupIndex;
  final int audioPositionMs;
  final bool audioCompleted;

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
    bool? savedOffline,
    int? count,
    ExamSection? section,
    String? testId,
    String? studyGroupId,
    String? roundId,
    AudioRole? groupAudioRole,
    bool? groupAutoAdvance,
    int? audioGroupIndex,
    int? audioPositionMs,
    bool? audioCompleted,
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
    savedOffline: savedOffline ?? this.savedOffline,
    section: section ?? this.section,
    testId: testId ?? this.testId,
    qStart: qStart,
    qEnd: qEnd,
    studyGroupId: studyGroupId ?? this.studyGroupId,
    roundId: roundId ?? this.roundId,
    groupAudioRole: groupAudioRole ?? this.groupAudioRole,
    groupAutoAdvance: groupAutoAdvance ?? this.groupAutoAdvance,
    audioGroupIndex: audioGroupIndex ?? this.audioGroupIndex,
    audioPositionMs: audioPositionMs ?? this.audioPositionMs,
    audioCompleted: audioCompleted ?? this.audioCompleted,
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
    case SessionSource.attempted:
      return (
        pickedIds: shuffled(
          allIds.where(progress.attemptedGroupIds.contains),
        ).take(count).toList(),
        resetSeen: false,
      );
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
  final attemptedIds = <int, Set<String>>{};

  for (final g in groups) {
    groupIds.putIfAbsent(g.part, () => []).add(g.id);
    var hasAnswer = false;
    for (final q in g.questions) {
      final key = SessionController.answerKey(g.id, q.no);
      total[g.part] = (total[g.part] ?? 0) + 1;
      if (answers[key] != null) hasAnswer = true;
      if (answers[key] == q.answer) {
        correct[g.part] = (correct[g.part] ?? 0) + 1;
        correctKeys.putIfAbsent(g.part, () => {}).add(key);
      } else {
        wrongKeys.putIfAbsent(g.part, () => {}).add(key);
      }
    }
    if (hasAnswer) attemptedIds.putIfAbsent(g.part, () => {}).add(g.id);
  }

  return {
    for (final part in groupIds.keys)
      part: PartOutcome(
        groupIds: groupIds[part]!,
        correct: correct[part] ?? 0,
        total: total[part] ?? 0,
        wrongQuestionKeys: wrongKeys[part] ?? const {},
        correctQuestionKeys: correctKeys[part] ?? const {},
        attemptedGroupIds: attemptedIds[part] ?? const {},
      ),
  };
}

class SessionController extends Notifier<PracticeState?> {
  @override
  PracticeState? build() => null;

  static String answerKey(String groupId, int qno) => '$groupId#$qno';

  /// Start a session. [groups] skips sampling (e.g. "retry wrong" from Result).
  /// [testIds] limits random sampling to those source tests (empty = all).
  Future<void> start({
    required int part,
    required SessionMode mode,
    required int count,
    SessionSource source = SessionSource.fresh,
    List<QuestionGroup>? groups,
    Set<String> testIds = const {},
  }) async {
    ref.read(practiceMediaCacheProvider).clearMemory();
    final scope = {
      for (final id in testIds)
        if (id.trim().isNotEmpty) id.trim(),
    };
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
        final content = ref.read(contentRepositoryProvider);
        final online = await content.isOnline;
        final indexFuture = content.scopedGroupIds(part, scope);
        final progressFuture = ref
            .read(offlineProgressServiceProvider)
            .get(uid, part);
        final allIds = await indexFuture;
        if (allIds.isEmpty) {
          final scoped = scope.isNotEmpty;
          _fail(
            online
                ? scoped
                      ? 'Không có câu hỏi Part $part trong các đề đã chọn. '
                            'Hãy chọn đề khác nhé.'
                      : 'Chưa có câu hỏi nào cho Part $part. '
                            'Dữ liệu đang được nhập — quay lại sau nhé.'
                : scoped
                ? 'Chưa tải đề nào có Part $part trong các đề đã chọn. '
                      'Hãy kết nối mạng và tải đề trong "Đề tải về".'
                : 'Chưa tải đề nào có Part $part. Hãy kết nối mạng và tải đề '
                      'trong "Đề tải về" để luyện offline.',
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
        picked = await content.groupsByIds(r.pickedIds);
        resetSeen = scope.isEmpty && r.resetSeen;
        if (picked.isEmpty) {
          // Online index may have been served from cache while the network
          // dropped; retry using only downloaded packs.
          final offlineIds = ref
              .read(offlinePackRepositoryProvider)
              .scopedGroupIdsForPart(part, scope);
          if (offlineIds.isNotEmpty) {
            final offlinePick = pickGroupIds(
              allIds: offlineIds,
              progress: progress,
              count: count,
              source: source,
            );
            picked = await content.groupsByIds(offlinePick.pickedIds);
            resetSeen = scope.isEmpty && offlinePick.resetSeen;
          }
        }
      }
      if (picked.isEmpty) {
        _fail(
          source == SessionSource.wrong
              ? scope.isEmpty
                    ? 'Part $part không còn câu sai nào để ôn. Tuyệt!'
                    : 'Không còn câu sai nào trong phạm vi đã chọn. Tuyệt!'
              : source == SessionSource.attempted
              ? scope.isEmpty
                    ? 'Chưa có câu đã làm nào được ghi nhận ở Part $part. '
                          'Hoàn thành một phiên bất kỳ sau bản cập nhật này '
                          'để bắt đầu ôn lại.'
                    : 'Chưa có câu đã làm nào trong phạm vi đã chọn. Hãy chọn '
                          'đề khác hoặc hoàn thành thêm một phiên sau '
                          'bản cập nhật này.'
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
      _fail(
        e is OfflineUnavailableException ? e.message : 'Lỗi tải câu hỏi: $e',
      );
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
    List<QuestionGroup>? groups,
    String? studyGroupId,
    String? roundId,
    AudioRole? groupAudioRole,
    bool groupAutoAdvance = true,
  }) async {
    ref.read(practiceMediaCacheProvider).clearMemory();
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
      studyGroupId: studyGroupId,
      roundId: roundId,
      groupAudioRole: groupAudioRole,
      groupAutoAdvance: groupAutoAdvance,
    );
    try {
      final sourceGroups =
          groups ??
          dedupeExamGroups(
            await ref
                .read(contentRepositoryProvider)
                .publishedExamGroups(testId, section),
          );
      final picked = groupsInRange(sourceGroups, from: qStart, to: qEnd);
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
      _fail(e is OfflineUnavailableException ? e.message : 'Lỗi tải đề: $e');
    }
  }

  /// Starts a fixed group round; the saved group IDs ensure every member gets
  /// exactly the same questions even if the published bank changes later.
  Future<void> startGroupRound({
    required String gid,
    required GroupRound round,
    required GroupProfile me,
    required AudioRole audioMode,
  }) async {
    try {
      final studyGroups = ref.read(studyGroupRepositoryProvider);
      await studyGroups.joinRound(
        gid: gid,
        rid: round.id,
        me: me,
        audioMode: audioMode,
      );
      final fixedGroups = await ref
          .read(groupRepositoryProvider)
          .groupsByIds(round.groupIds);
      if (fixedGroups.length != round.groupIds.length) {
        throw StateError('Một số câu hỏi của bài này không còn tồn tại.');
      }
      final selected = groupsInRange(
        fixedGroups,
        from: round.qStart,
        to: round.qEnd,
      );
      final total = selected.fold(
        0,
        (sum, group) => sum + group.questions.length,
      );
      if (selected.isEmpty || total != round.questionCount) {
        throw StateError('Số câu trong bài không khớp với dữ liệu đã chọn.');
      }

      await startExam(
        testId: round.testId,
        section: round.section,
        qStart: round.qStart,
        qEnd: round.qEnd,
        groups: fixedGroups,
        studyGroupId: gid,
        roundId: round.id,
        groupAudioRole: audioMode,
      );
      final current = state;
      if (current?.phase == PracticePhase.ready) {
        await studyGroups.markDoing(
          gid: gid,
          rid: round.id,
          uid: me.uid,
          sessionId: current!.sessionId,
          total: current.totalQuestions,
        );
      }
    } catch (error) {
      _fail('Không mở được bài nhóm: $error');
    }
  }

  Future<void> setGroupAudioRole(AudioRole role) async {
    final s = state;
    if (s == null || s.studyGroupId == null || s.roundId == null) return;
    await ref
        .read(studyGroupRepositoryProvider)
        .setAudioMode(
          s.studyGroupId!,
          s.roundId!,
          ref.read(authStateProvider).value!.uid,
          role,
        );
    state = s.copyWith(groupAudioRole: role);
    _syncMediaPreload();
    await _persist();
  }

  void setGroupAutoAdvance(bool enabled) {
    final s = state;
    if (s == null) return;
    state = s.copyWith(groupAutoAdvance: enabled);
    _persist().ignore();
  }

  void setListeningAudioProgress({
    required int groupIndex,
    required int positionMs,
    required bool completed,
  }) {
    final s = state;
    if (s == null || s.phase != PracticePhase.ready) return;
    final index = groupIndex.clamp(
      0,
      s.groups.isEmpty ? 0 : s.groups.length - 1,
    );
    if (s.audioGroupIndex == index &&
        s.audioPositionMs == positionMs &&
        s.audioCompleted == completed) {
      return;
    }
    state = s.copyWith(
      audioGroupIndex: index,
      audioPositionMs: positionMs,
      audioCompleted: completed,
    );
    _persist().ignore();
  }

  void _fail(String msg) =>
      state = state?.copyWith(phase: PracticePhase.error, error: msg);

  void _syncMediaPreload() {
    final s = state;
    if (s == null) return;
    ref
        .read(practiceMediaCacheProvider)
        .preloadGroups(
          s.groups,
          currentIndex: s.groupIndex,
          includeAudio: s.groupAudioRole != AudioRole.speaker,
        );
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
        studyGroupId: s.studyGroupId,
        roundId: s.roundId,
        groupAudioRole: s.groupAudioRole,
        groupAutoAdvance: s.groupAutoAdvance,
        audioGroupIndex: s.audioGroupIndex,
        audioPositionMs: s.audioPositionMs,
        audioCompleted: s.audioCompleted,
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
    // locked accounts get no content; keep the snapshot for after unlock
    final unlocked =
        (await ref.read(appUserProvider.future))?.examsUnlocked ?? false;
    if (!unlocked) return false;
    ref.read(practiceMediaCacheProvider).clearMemory();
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
      studyGroupId: p.studyGroupId,
      roundId: p.roundId,
      groupAudioRole: p.groupAudioRole,
      groupAutoAdvance: p.groupAutoAdvance,
    );
    try {
      final groups = groupsInRange(
        await ref.read(contentRepositoryProvider).groupsByIds(p.groupIds),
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
        audioGroupIndex: p.audioGroupIndex,
        audioPositionMs: p.audioPositionMs,
        audioCompleted: p.audioCompleted,
      );
      _syncMediaPreload();
      return true;
    } catch (e) {
      _fail('Lỗi tải lại phiên: $e');
      return false;
    }
  }

  /// Load an already-saved finished session for read-only review/history.
  /// This does not write progress or resume state; it only reuses the normal
  /// GroupView/Review rendering pipeline.
  void loadFinished(PracticeSession session, List<QuestionGroup> groups) {
    final section = ExamSection.values.asNameMap()[session.section];
    state = PracticeState(
      phase: PracticePhase.finished,
      part: session.part,
      mode: session.mode,
      source: session.source,
      count: groups.length,
      groups: groups,
      groupIndex: 0,
      answers: session.answers,
      sessionId: session.id,
      startedAt: session.startedAt,
      correctCount: session.correct,
      durationSec: session.durationSec,
      section: section,
      testId: session.testId,
      qStart: session.qStart,
      qEnd: session.qEnd,
      studyGroupId: session.studyGroupId,
      roundId: session.roundId,
      groupAudioRole: AudioRole.values.asNameMap()[session.groupAudioRole],
    );
    _syncMediaPreload();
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
      studyGroupId: s.studyGroupId,
      roundId: s.roundId,
      groupAudioRole: s.groupAudioRole?.name,
      parts: partIds,
      groupIds: [for (final g in s.groups) g.id],
      answers: s.answers,
      correct: correct,
      total: total,
      durationSec: duration,
      startedAt: s.startedAt,
    );
    final leaderboardEntry = _leaderboardEntryFor(uid, session);
    final attempts = firstAttempts(s.groups, s.answers);
    var queued = false;
    try {
      await ref
          .read(progressRepositoryProvider)
          .saveSession(
            uid: uid,
            session: session,
            outcomes: outcomes,
            resetSeen: s.resetSeen,
          );
    } catch (_) {
      // Offline (or server unavailable): keep the result in the local outbox
      // and sync it automatically when the network returns.
      try {
        await ref
            .read(pendingResultStoreProvider)
            .add(
              uid,
              PendingResult(
                id: session.id,
                createdAt: DateTime.now(),
                session: session,
                outcomes: outcomes,
                resetSeen: s.resetSeen,
                leaderboard: leaderboardEntry,
                attempts: attempts,
              ),
            );
        queued = true;
      } catch (_) {
        // persistence failure must not block the result screen
        state = state?.copyWith(saveFailed: true);
        return;
      }
    }
    try {
      final local = ref.read(localProgressStoreProvider);
      for (final entry in outcomes.entries) {
        await local.applyOutcome(
          uid,
          entry.key,
          entry.value,
          resetSeen: s.resetSeen,
          singlePart: outcomes.length == 1,
        );
      }
    } catch (_) {
      // Local progress snapshot is best-effort.
    }
    ref.read(sessionCompletionVersionProvider.notifier).bump();
    if (queued) {
      await _clearPending();
      state = state?.copyWith(savedOffline: true);
      ref.invalidate(pendingResultsProvider);
      return;
    }
    _clearPending().ignore();
    if (s.studyGroupId != null && s.roundId != null) {
      final user = ref.read(authStateProvider).value;
      final profile = ref.read(appUserProvider).value;
      try {
        await ref
            .read(studyGroupRepositoryProvider)
            .submit(
              gid: s.studyGroupId!,
              rid: s.roundId!,
              me: (
                uid: uid,
                name: resolveGroupProfileName(
                  profileName: profile?.displayName,
                  authName: user?.displayName,
                  email: user?.email,
                ),
                photoUrl: profile?.photoUrl ?? user?.photoURL,
              ),
              audioMode: s.groupAudioRole ?? AudioRole.own,
              sessionId: s.sessionId,
              total: total,
              correct: correct,
              durationSec: duration,
            );
      } catch (_) {
        state = state?.copyWith(saveFailed: true);
      }
    }
    await _recordExtras(uid, session, attempts, leaderboardEntry);
  }

  LeaderboardEntry? _leaderboardEntryFor(String uid, PracticeSession session) {
    if (!isRankableSession(session)) return null;
    final profile = ref.read(appUserProvider).value;
    final user = ref.read(authStateProvider).value;
    final showName = profile?.settings.showOnLeaderboard ?? true;
    return LeaderboardEntry(
      uid: uid,
      correct: session.correct,
      total: session.total,
      durationSec: session.durationSec,
      sessionId: session.id,
      anonymous: !showName,
      displayName: showName
          ? (profile?.displayName ?? user?.displayName)
          : null,
      photoUrl: showName ? (profile?.photoUrl ?? user?.photoURL) : null,
    );
  }

  /// Leaderboard entry and difficulty counters. Best effort: failures here
  /// must not flag the session as unsaved or block the result screen.
  Future<void> _recordExtras(
    String uid,
    PracticeSession session,
    List<FirstAttempt> attempts,
    LeaderboardEntry? leaderboardEntry,
  ) async {
    if (leaderboardEntry != null && isRankableSession(session)) {
      try {
        final section = ExamSection.values.byName(session.section!);
        await ref
            .read(leaderboardRepositoryProvider)
            .submit(
              uid: uid,
              board: leaderboardBoardId(session.testId!, section),
              entry: leaderboardEntry,
            );
      } catch (_) {}
    }
    try {
      await ref
          .read(questionStatsRepositoryProvider)
          .record(uid: uid, attempts: attempts);
    } catch (_) {}
    ref.invalidate(questionStatsProvider);
  }

  /// Drop the session (quit / leave result). Also forgets the resume snapshot.
  void reset() {
    if (state?.phase == PracticePhase.ready) _clearPending().ignore();
    ref.read(practiceMediaCacheProvider).clearMemory();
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
