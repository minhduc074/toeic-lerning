import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/leaderboard.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/models/question_stats.dart';

PracticeSession session({
  SessionSource source = SessionSource.exam,
  String? section = 'listening',
  String? testId = 'T01',
  int total = 100,
  String? studyGroupId,
  String? groupAudioRole,
}) => PracticeSession(
  id: 's',
  part: 1,
  mode: SessionMode.test,
  source: source,
  section: section,
  testId: testId,
  total: total,
  studyGroupId: studyGroupId,
  groupAudioRole: groupAudioRole,
);

LeaderboardEntry entry(int correct, int sec) => LeaderboardEntry(
  uid: 'u',
  correct: correct,
  total: 100,
  durationSec: sec,
  sessionId: 's',
);

void main() {
  group('difficulty', () {
    test('needs at least 3 learners before showing a band', () {
      expect(const QuestionStat(attempts: 2, correct: 2).band, isNull);
      expect(
        const QuestionStat(attempts: 2, correct: 2).difficultyIndex,
        isNull,
      );
      expect(
        const QuestionStat(attempts: 3, correct: 3).band,
        DifficultyBand.easy,
      );
    });

    test('bands follow accuracy thresholds', () {
      DifficultyBand? bandOf(int correct) =>
          QuestionStat(attempts: 10, correct: correct).band;
      expect(bandOf(10), DifficultyBand.easy);
      expect(bandOf(8), DifficultyBand.easy);
      expect(bandOf(7), DifficultyBand.medium);
      expect(bandOf(5), DifficultyBand.medium);
      expect(bandOf(4), DifficultyBand.hard);
      expect(bandOf(0), DifficultyBand.hard);
    });

    test('difficulty index is 1 - accuracy', () {
      expect(
        const QuestionStat(attempts: 4, correct: 1).difficultyIndex,
        closeTo(0.75, 1e-9),
      );
    });

    test('firstAttempts covers answered questions only, with correctness', () {
      final groups = [
        QuestionGroup(
          id: 'g1',
          part: 3,
          questions: const [
            Question(no: 32, answer: 'A'),
            Question(no: 33, answer: 'B'),
          ],
        ),
      ];
      final attempts = firstAttempts(groups, {'g1#32': 'A', 'g1#33': 'C'});
      expect(attempts.map((a) => a.key), ['g1#32', 'g1#33']);
      expect(attempts.map((a) => a.correct), [true, false]);
      expect(firstAttempts(groups, const {}), isEmpty);
    });
  });

  group('leaderboard', () {
    test('more correct wins, then less time', () {
      expect(entry(80, 3000).beats(null), isTrue);
      expect(entry(81, 5000).beats(entry(80, 1000)), isTrue);
      expect(entry(80, 1000).beats(entry(80, 2000)), isTrue);
      expect(entry(80, 2000).beats(entry(80, 1000)), isFalse);
      expect(entry(79, 100).beats(entry(80, 9000)), isFalse);
    });

    test('only complete exam sections are rankable', () {
      expect(isRankableSession(session()), isTrue);
      expect(isRankableSession(session(total: 99)), isFalse);
      expect(isRankableSession(session(source: SessionSource.fresh)), isFalse);
      expect(isRankableSession(session(section: null)), isFalse);
      expect(isRankableSession(session(testId: null)), isFalse);
    });

    test('group rounds rank only when self-listening', () {
      expect(
        isRankableSession(session(studyGroupId: 'g1', groupAudioRole: 'own')),
        isTrue,
      );
      expect(
        isRankableSession(
          session(studyGroupId: 'g1', groupAudioRole: 'speaker'),
        ),
        isFalse,
      );
      expect(
        isRankableSession(session(studyGroupId: 'g1', groupAudioRole: 'host')),
        isFalse,
      );
      expect(isRankableSession(session(studyGroupId: 'g1')), isFalse);
    });

    test('board id is per test and section', () {
      expect(leaderboardBoardId('T01', ExamSection.reading), 'T01_reading');
    });

    test('anonymous entries never expose the name', () {
      const e = LeaderboardEntry(
        uid: 'u',
        correct: 1,
        total: 100,
        durationSec: 1,
        sessionId: 's',
        displayName: 'Minh',
        anonymous: true,
      );
      expect(e.name, 'Ẩn danh');
    });
  });
}
