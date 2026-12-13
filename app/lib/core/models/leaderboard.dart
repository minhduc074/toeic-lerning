import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'converters.dart';
import 'exam.dart';
import 'practice_session.dart';

/// `examLeaderboards/{testId}_{section}/entries/{uid}` — the user's best
/// finished exam section. See docs/DESIGN.md §5.1.
part 'leaderboard.freezed.dart';
part 'leaderboard.g.dart';

@Freezed(fromJson: true, toJson: true)
abstract class LeaderboardEntry with _$LeaderboardEntry {
  const LeaderboardEntry._();

  const factory LeaderboardEntry({
    required String uid,
    required int correct,
    required int total,
    required int durationSec,
    required String sessionId,

    /// Null when the user hid their name; the name is dropped from the doc
    /// itself (not only from the UI).
    String? displayName,
    String? photoUrl,
    @Default(false) bool anonymous,
    @TimestampConverter() DateTime? updatedAt,
  }) = _LeaderboardEntry;

  /// Better = more correct answers, then less time.
  bool beats(LeaderboardEntry? other) =>
      other == null ||
      correct > other.correct ||
      (correct == other.correct && durationSec < other.durationSec);

  String get name => anonymous ? 'Ẩn danh' : (displayName ?? 'Ẩn danh');

  factory LeaderboardEntry.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) => LeaderboardEntry.fromJson({'uid': doc.id, ...?doc.data()});

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      _$LeaderboardEntryFromJson(json);
}

/// Board id for one exam section of one test, e.g. `T01_listening`.
String leaderboardBoardId(String testId, ExamSection section) =>
    '${testId}_${section.name}';

/// Only complete exam sections are ranked; partial/unfinished ones are not.
bool isRankableSession(PracticeSession s) {
  final section = s.section;
  if (s.source != SessionSource.exam || section == null) return false;
  final parsed = ExamSection.values.asNameMap()[section];
  return parsed != null &&
      s.testId != null &&
      s.total == parsed.expectedQuestions &&
      (s.studyGroupId == null || s.groupAudioRole == 'own');
}
