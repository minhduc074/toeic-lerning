import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/question_group.dart';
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

  bool get finished => phase == PracticePhase.finished;
  bool get isTest => mode == SessionMode.test;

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
  }) => PracticeState(
    phase: phase ?? this.phase,
    part: part,
    mode: mode,
    source: source,
    count: count,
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
  );
}

/// Picks [count] groups from [all] for a session. See DESIGN §6.
///
/// - fresh: unseen first; if short, top up with seen ones and start a new
///   cycle (`resetSeen`), so the bank is walked without repeats.
/// - mixed: anything, uniformly.
/// - wrong: groups that still hold a wrongly answered question.
({List<QuestionGroup> picked, bool resetSeen}) pickGroups({
  required List<QuestionGroup> all,
  required PartProgress progress,
  required int count,
  required SessionSource source,
  Random? random,
}) {
  final rnd = random ?? Random();
  List<QuestionGroup> shuffled(Iterable<QuestionGroup> it) =>
      [...it]..shuffle(rnd);

  switch (source) {
    case SessionSource.wrong:
      final ids = {
        for (final k in progress.wrongQuestionKeys) k.split('#').first,
      };
      return (
        picked: shuffled(
          all.where((g) => ids.contains(g.id)),
        ).take(count).toList(),
        resetSeen: false,
      );
    case SessionSource.mixed:
      return (picked: shuffled(all).take(count).toList(), resetSeen: false);
    case SessionSource.fresh:
      final unseen = shuffled(
        all.where((g) => !progress.seenGroupIds.contains(g.id)),
      );
      if (unseen.length >= count) {
        return (picked: unseen.take(count).toList(), resetSeen: false);
      }
      final seen = shuffled(
        all.where((g) => progress.seenGroupIds.contains(g.id)),
      );
      return (
        picked: [...unseen, ...seen].take(count).toList(),
        resetSeen: true,
      );
  }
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
        final all = await ref
            .read(groupRepositoryProvider)
            .publishedGroups(part);
        if (all.isEmpty) {
          _fail(
            'Chưa có câu hỏi nào cho Part $part. '
            'Dữ liệu đang được nhập — quay lại sau nhé.',
          );
          return;
        }
        final progress = await ref
            .read(progressRepositoryProvider)
            .get(uid, part);
        final r = pickGroups(
          all: all,
          progress: progress,
          count: count,
          source: source,
        );
        picked = r.picked;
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
      _prefetch(1);
      await _persist();
      ref.invalidate(pendingSessionProvider);
    } catch (e) {
      _fail('Lỗi tải câu hỏi: $e');
    }
  }

  void _fail(String msg) =>
      state = state?.copyWith(phase: PracticePhase.error, error: msg);

  void _prefetch(int index) {
    final s = state;
    if (s != null && index < s.groups.length) {
      ref.read(groupRepositoryProvider).prefetch(s.groups[index]);
    }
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
    _prefetch(index + 1);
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
    state = PracticeState(
      phase: PracticePhase.loading,
      part: p.part,
      mode: p.mode,
      source: p.source,
      count: p.groupIds.length,
    );
    try {
      final groups = await ref
          .read(groupRepositoryProvider)
          .groupsByIds(p.groupIds);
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
      _prefetch(p.groupIndex + 1);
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

    var correct = 0, total = 0;
    final wrongKeys = <String>{}, correctKeys = <String>{};
    for (final g in s.groups) {
      for (final q in g.questions) {
        total++;
        final key = answerKey(g.id, q.no);
        if (s.answers[key] == q.answer) {
          correct++;
          correctKeys.add(key);
        } else {
          wrongKeys.add(key);
        }
      }
    }
    final duration = DateTime.now().difference(s.startedAt!).inSeconds;

    state = s.copyWith(
      phase: PracticePhase.finished,
      correctCount: correct,
      durationSec: duration,
      groupIndex: 0,
    );

    try {
      final uid = ref.read(authStateProvider).value!.uid;
      await ref
          .read(progressRepositoryProvider)
          .saveSession(
            uid: uid,
            session: PracticeSession(
              id: s.sessionId,
              part: s.part,
              mode: s.mode,
              source: s.source,
              groupIds: [for (final g in s.groups) g.id],
              answers: s.answers,
              correct: correct,
              total: total,
              durationSec: duration,
              startedAt: s.startedAt,
            ),
            wrongQuestionKeys: wrongKeys,
            correctQuestionKeys: correctKeys,
            resetSeen: s.resetSeen,
          );
    } catch (_) {
      // persistence failure must not block the result screen
      state = state?.copyWith(saveFailed: true);
    }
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
