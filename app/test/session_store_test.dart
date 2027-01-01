import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/study_group.dart';
import 'package:toeic_app/features/practice/session_store.dart';

void main() {
  test('pending group session preserves round and audio preferences', () {
    const pending = PendingSession(
      uid: 'member-1',
      part: 5,
      mode: SessionMode.test,
      source: SessionSource.exam,
      groupIds: ['q101', 'q102', 'q103', 'q104', 'q105'],
      groupIndex: 2,
      answers: {'q101#101': 'A'},
      sessionId: 'session-1',
      elapsedSec: 48,
      resetSeen: false,
      section: ExamSection.reading,
      testId: 'TG-EMU',
      qStart: 101,
      qEnd: 105,
      studyGroupId: 'group-1',
      roundId: 'round-1',
      groupAudioRole: AudioRole.speaker,
      groupAutoAdvance: false,
      audioGroupIndex: 3,
      audioPositionMs: 12500,
      audioCompleted: true,
    );

    final restored = PendingSession.fromJson(pending.toJson());

    expect(restored.studyGroupId, 'group-1');
    expect(restored.roundId, 'round-1');
    expect(restored.groupAudioRole, AudioRole.speaker);
    expect(restored.groupAutoAdvance, isFalse);
    expect(restored.audioGroupIndex, 3);
    expect(restored.audioPositionMs, 12500);
    expect(restored.audioCompleted, isTrue);
    expect(restored.groupIds, pending.groupIds);
    expect(restored.answers, pending.answers);
  });

  test('finished session parses legacy fresh source written as new', () {
    final session = PracticeSession.fromJson({
      'id': 's1',
      'part': 5,
      'mode': 'practice',
      'source': 'new',
      'groupIds': const <String>[],
      'answers': const <String, String>{},
    });

    expect(session.source, SessionSource.fresh);
  });

  test('pending session preserves the attempted review source', () {
    const pending = PendingSession(
      uid: 'u1',
      part: 5,
      mode: SessionMode.practice,
      source: SessionSource.attempted,
      groupIds: ['g1'],
      groupIndex: 0,
      answers: {},
      sessionId: 's-attempted',
      elapsedSec: 3,
      resetSeen: false,
    );

    expect(
      PendingSession.fromJson(pending.toJson()).source,
      SessionSource.attempted,
    );
  });

  test('finished session parses the attempted review source', () {
    final session = PracticeSession.fromJson({
      'id': 's1',
      'part': 5,
      'mode': 'practice',
      'source': 'attempted',
      'groupIds': const <String>[],
      'answers': const <String, String>{},
    });

    expect(session.source, SessionSource.attempted);
  });
}
