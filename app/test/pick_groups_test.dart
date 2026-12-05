import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

QuestionGroup g(String id) => QuestionGroup(
  id: id,
  part: 5,
  questions: [Question(no: int.parse(id.substring(1)), answer: 'A')],
);

void main() {
  final all = [for (var i = 1; i <= 10; i++) g('g$i')];

  test('fresh picks only unseen groups when enough remain', () {
    final r = pickGroups(
      all: all,
      progress: PartProgress(
        seenGroupIds: {for (var i = 1; i <= 5; i++) 'g$i'},
      ),
      count: 5,
      source: SessionSource.fresh,
      random: Random(1),
    );
    expect(r.resetSeen, isFalse);
    expect(r.picked.map((x) => x.id).toSet(), {
      for (var i = 6; i <= 10; i++) 'g$i',
    });
  });

  test('fresh tops up with seen groups and starts a new cycle', () {
    final r = pickGroups(
      all: all,
      progress: PartProgress(
        seenGroupIds: {for (var i = 1; i <= 8; i++) 'g$i'},
      ),
      count: 5,
      source: SessionSource.fresh,
      random: Random(2),
    );
    expect(r.resetSeen, isTrue);
    expect(r.picked, hasLength(5));
    expect(r.picked.map((x) => x.id), containsAll(['g9', 'g10']));
    expect(r.picked.map((x) => x.id).toSet(), hasLength(5));
  });

  test('wrong picks groups holding wrong question keys', () {
    final r = pickGroups(
      all: all,
      progress: const PartProgress(wrongQuestionKeys: {'g3#3', 'g7#7'}),
      count: 5,
      source: SessionSource.wrong,
    );
    expect(r.picked.map((x) => x.id).toSet(), {'g3', 'g7'});
  });
}
