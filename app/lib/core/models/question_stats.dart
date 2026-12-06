import 'package:cloud_firestore/cloud_firestore.dart';

import 'question_group.dart';

/// `questionStats/{groupId}#{no}` — aggregate of every learner's FIRST
/// answer to that question. Each user is counted once (see
/// `questionStats/{key}/answers/{uid}` markers).
class QuestionStat {
  const QuestionStat({required this.attempts, required this.correct});

  /// Minimum distinct learners before a difficulty is shown.
  static const minRaters = 3;

  final int attempts;
  final int correct;

  factory QuestionStat.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return QuestionStat(
      attempts: (data['attempts'] as num?)?.toInt() ?? 0,
      correct: (data['correct'] as num?)?.toInt() ?? 0,
    );
  }

  bool get enoughData => attempts >= minRaters;

  /// Share of learners who answered correctly (0..1).
  double get accuracy => attempts == 0 ? 0 : correct / attempts;

  /// 0 = everyone right (easy), 1 = everyone wrong (hard). Null until
  /// [enoughData].
  double? get difficultyIndex => enoughData ? 1 - accuracy : null;

  DifficultyBand? get band => enoughData ? DifficultyBand.of(accuracy) : null;
}

enum DifficultyBand {
  easy('Dễ'),
  medium('Trung bình'),
  hard('Khó');

  const DifficultyBand(this.label);

  final String label;

  /// Thresholds on accuracy: ≥80% easy, ≥50% medium, otherwise hard.
  static DifficultyBand of(double accuracy) => accuracy >= 0.8
      ? easy
      : accuracy >= 0.5
      ? medium
      : hard;
}

/// One learner's first answer to one question.
class FirstAttempt {
  const FirstAttempt({required this.key, required this.correct});

  final String key;
  final bool correct;
}

/// First answers for every answered question in [groups]. Unanswered
/// questions produce no attempt. [answers] is `groupId#no` → letter, which
/// holds the final submitted choice in test/exam mode and the single choice
/// in practice mode, so it is always the first (and only) attempt counted.
List<FirstAttempt> firstAttempts(
  List<QuestionGroup> groups,
  Map<String, String> answers,
) => [
  for (final g in groups)
    for (final q in g.questions)
      if (answers['${g.id}#${q.no}'] case final chosen?)
        FirstAttempt(
          key: questionStatKey(g.id, q.no),
          correct: chosen == q.answer,
        ),
];

String questionStatKey(String groupId, int no) => '$groupId#$no';
