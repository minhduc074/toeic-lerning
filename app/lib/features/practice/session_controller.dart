import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/question_group.dart';

enum PracticePhase { loading, ready, error }

class PracticeState {
  const PracticeState({
    required this.phase,
    required this.part,
    required this.mode,
    required this.count,
    this.groups = const [],
    this.groupIndex = 0,
    this.answers = const {},
    this.error,
    this.sessionId = '',
    this.startedAt,
    this.finished = false,
    this.correctCount = 0,
  });

  final PracticePhase phase;
  final int part;
  final SessionMode mode;
  final int count;
  final List<QuestionGroup> groups;
  final int groupIndex;
  final Map<String, String> answers; // 'groupId#qno' -> chosen letter
  final String? error;
  final String sessionId;
  final DateTime? startedAt;
  final bool finished;
  final int correctCount;

  QuestionGroup? get currentGroup =>
      groupIndex < groups.length ? groups[groupIndex] : null;

  bool get isLastGroup => groupIndex >= groups.length - 1;

  int get totalQuestions =>
      groups.fold(0, (sum, g) => sum + g.questions.length);

  PracticeState copyWith({
    PracticePhase? phase,
    List<QuestionGroup>? groups,
    int? groupIndex,
    Map<String, String>? answers,
    String? error,
    String? sessionId,
    DateTime? startedAt,
    bool? finished,
    int? correctCount,
  }) =>
      PracticeState(
        phase: phase ?? this.phase,
        part: part,
        mode: mode,
        count: count,
        groups: groups ?? this.groups,
        groupIndex: groupIndex ?? this.groupIndex,
        answers: answers ?? this.answers,
        error: error,
        sessionId: sessionId ?? this.sessionId,
        startedAt: startedAt ?? this.startedAt,
        finished: finished ?? this.finished,
        correctCount: correctCount ?? this.correctCount,
      );
}

class SessionController extends Notifier<PracticeState?> {
  @override
  PracticeState? build() => null;

  static String answerKey(String groupId, int qno) => '$groupId#$qno';

  /// Sample `count` published groups for [part] without repeating seen ones.
  /// When the pool runs out, the cycle resets (all groups become eligible).
  Future<void> start({
    required int part,
    required SessionMode mode,
    required int count,
  }) async {
    state = PracticeState(
        phase: PracticePhase.loading, part: part, mode: mode, count: count);
    try {
      final uid = ref.read(authStateProvider).value!.uid;
      final groupRepo = ref.read(groupRepositoryProvider);
      final progressRepo = ref.read(progressRepositoryProvider);

      final all = await groupRepo.publishedGroups(part);
      if (all.isEmpty) {
        state = state!.copyWith(
            phase: PracticePhase.error,
            error: 'Chưa có câu hỏi nào cho Part $part. '
                'Dữ liệu đang được nhập — quay lại sau nhé.');
        return;
      }
      final progress = await progressRepo.get(uid, part);
      final unseen =
          all.where((g) => !progress.seenGroupIds.contains(g.id)).toList();

      final reset = unseen.length < count;
      final pool = reset ? all : unseen;
      final shuffled = [...pool]..shuffle(Random());
      final selected = shuffled.take(count).toList();

      state = state!.copyWith(
        phase: PracticePhase.ready,
        groups: selected,
        answers: const {},
        groupIndex: 0,
        sessionId:
            '${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(1 << 16)}',
        startedAt: DateTime.now(),
      );
      // remember whether this session triggered a cycle reset
      _resetSeen = reset;
    } catch (e) {
      state = state?.copyWith(
          phase: PracticePhase.error, error: 'Lỗi tải câu hỏi: $e');
    }
  }

  bool _resetSeen = false;

  void answer(String groupId, int qno, String letter) {
    final s = state;
    if (s == null || s.phase != PracticePhase.ready) return;
    final key = answerKey(groupId, qno);
    if (s.answers.containsKey(key)) return; // one attempt per question
    state = s.copyWith(answers: {...s.answers, key: letter});
  }

  bool isCorrect(QuestionGroup group, int qno) {
    final s = state;
    if (s == null) return false;
    final chosen = s.answers[answerKey(group.id, qno)];
    final q = group.questions.firstWhere((q) => q.no == qno);
    return chosen != null && chosen == q.answer;
  }

  /// Advance to the next group, or finish + persist when done.
  Future<void> next() async {
    final s = state;
    if (s == null) return;
    if (!s.isLastGroup) {
      state = s.copyWith(groupIndex: s.groupIndex + 1);
      return;
    }
    await finish();
  }

  Future<void> finish() async {
    final s = state;
    if (s == null || s.finished) return;

    int correct = 0, total = 0;
    final wrongKeys = <String>{};
    for (final g in s.groups) {
      for (final q in g.questions) {
        total++;
        final key = answerKey(g.id, q.no);
        if (s.answers[key] == q.answer) {
          correct++;
        } else {
          wrongKeys.add(key);
        }
      }
    }

    state = s.copyWith(finished: true, correctCount: correct);

    try {
      final uid = ref.read(authStateProvider).value!.uid;
      final duration = DateTime.now().difference(s.startedAt!).inSeconds;
      final session = PracticeSession(
        id: s.sessionId,
        part: s.part,
        mode: s.mode,
        source: SessionSource.fresh,
        groupIds: [for (final g in s.groups) g.id],
        answers: s.answers,
        correct: correct,
        total: total,
        durationSec: duration,
        startedAt: s.startedAt,
      );
      await ref.read(progressRepositoryProvider).saveSession(
            uid: uid,
            session: session,
            part: s.part,
            newlySeenGroupIds: {for (final g in s.groups) g.id},
            wrongQuestionKeys: wrongKeys,
            resetSeen: _resetSeen,
            correct: correct,
            total: total,
          );
    } catch (_) {
      // session persistence failure must not block the result screen
    }
  }

  void reset() => state = null;
}

final sessionControllerProvider =
    NotifierProvider<SessionController, PracticeState?>(SessionController.new);
