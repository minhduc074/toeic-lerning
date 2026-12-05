import 'package:cloud_firestore/cloud_firestore.dart';

/// `users/{uid}/sessions/{id}` + `partProgress/{part}`.
/// See docs/DESIGN.md §5.1.

enum SessionMode { practice, test }

enum SessionSource { fresh, mixed, wrong }

class PracticeSession {
  const PracticeSession({
    required this.id,
    required this.part,
    required this.mode,
    required this.source,
    required this.groupIds,
    this.answers = const {},
    this.correct = 0,
    this.total = 0,
    this.durationSec = 0,
    this.startedAt,
    this.finishedAt,
  });

  final String id;
  final int part;
  final SessionMode mode;
  final SessionSource source;
  final List<String> groupIds;

  /// `groupId#questionNo` → chosen option key.
  final Map<String, String> answers;
  final int correct;
  final int total;
  final int durationSec;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  factory PracticeSession.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final j = doc.data() ?? const <String, dynamic>{};
    return PracticeSession(
      id: doc.id,
      part: j['part'] as int,
      mode: SessionMode.values.firstWhere((e) => e.name == j['mode'],
          orElse: () => SessionMode.practice),
      source: SessionSource.values.firstWhere((e) => e.name == j['source'],
          orElse: () => SessionSource.fresh),
      groupIds: [
        for (final g in (j['groupIds'] as List? ?? [])) g as String
      ],
      answers: Map<String, String>.from(j['answers'] as Map? ?? const {}),
      correct: (j['correct'] ?? 0) as int,
      total: (j['total'] ?? 0) as int,
      durationSec: (j['durationSec'] ?? 0) as int,
      startedAt: (j['startedAt'] as Timestamp?)?.toDate(),
      finishedAt: (j['finishedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() => {
        'part': part,
        'mode': mode.name,
        'source': source.name,
        'groupIds': groupIds,
        'answers': answers,
        'correct': correct,
        'total': total,
        'durationSec': durationSec,
        if (startedAt != null) 'startedAt': Timestamp.fromDate(startedAt!),
        if (finishedAt != null) 'finishedAt': Timestamp.fromDate(finishedAt!),
      };
}

class PartProgress {
  const PartProgress({
    this.seenGroupIds = const {},
    this.wrongQuestionKeys = const {},
    this.cycle = 0,
  });

  final Set<String> seenGroupIds;

  /// `groupId#questionNo` of questions answered wrong.
  final Set<String> wrongQuestionKeys;
  final int cycle;

  factory PartProgress.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final j = doc.data() ?? const <String, dynamic>{};
    return PartProgress(
      seenGroupIds: {
        for (final g in (j['seenGroupIds'] as List? ?? [])) g as String
      },
      wrongQuestionKeys: {
        for (final k in (j['wrongQuestionKeys'] as List? ?? [])) k as String
      },
      cycle: (j['cycle'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'seenGroupIds': seenGroupIds.toList()..sort(),
        'wrongQuestionKeys': wrongQuestionKeys.toList()..sort(),
        'cycle': cycle,
      };
}
