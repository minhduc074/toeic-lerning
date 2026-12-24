import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/study_group.dart';

RoundParticipant person(
  String name, {
  ParticipantStatus status = ParticipantStatus.submitted,
  bool show = false,
  int? correct,
  int? sec,
}) => RoundParticipant(
  uid: name,
  name: name,
  status: status,
  total: 100,
  showScore: show,
  correct: correct,
  durationSec: sec,
);

void main() {
  group('join code', () {
    test('generated codes use only digits', () {
      final rnd = Random(7);
      for (var i = 0; i < 200; i++) {
        final code = generateJoinCode(rnd);
        expect(code.length, joinCodeLength);
        expect(code, matches(RegExp(r'^[0-9]{6}$')));
        expect(normalizeJoinCode(code), code);
      }
    });

    test('normalize ignores spaces and dashes', () {
      expect(normalizeJoinCode(' 12-34 56 '), '123456');
      expect(normalizeJoinCode('000001'), '000001');
    });

    test('normalize rejects wrong length and non-digits', () {
      expect(normalizeJoinCode('12345'), isNull);
      expect(normalizeJoinCode('1234567'), isNull);
      expect(normalizeJoinCode('ABCD23'), isNull);
      expect(normalizeJoinCode('12345A'), isNull);
      expect(normalizeJoinCode(''), isNull);
    });
  });

  test('part ranges cover 1–200 contiguously and match sections', () {
    var next = 1;
    for (var part = 1; part <= 7; part++) {
      final (from, to) = partQuestionRanges[part]!;
      expect(from, next, reason: 'part $part');
      expect(to, greaterThanOrEqualTo(from));
      next = to + 1;
    }
    expect(next, 201);
    expect(partQuestionRanges[1]!.$1, ExamSection.listening.firstQuestionNo);
    expect(partQuestionRanges[4]!.$2, ExamSection.listening.lastQuestionNo);
    expect(partQuestionRanges[5]!.$1, ExamSection.reading.firstQuestionNo);
    expect(partQuestionRanges[7]!.$2, ExamSection.reading.lastQuestionNo);
  });

  group('round results', () {
    test('visible scores first by correct then time, hidden, then working', () {
      final sorted = sortRoundResults([
        person('dung', status: ParticipantStatus.doing),
        person('chi'),
        person('an', show: true, correct: 70, sec: 900),
        person('binh', show: true, correct: 80, sec: 1200),
        person('em', show: true, correct: 70, sec: 600),
        person('giang', status: ParticipantStatus.joined),
        person('ha', show: true, correct: 90, sec: 2000),
      ]);
      expect(sorted.map((p) => p.name), [
        'ha',
        'binh',
        'em',
        'an',
        'chi',
        'dung',
        'giang',
      ]);
    });

    test('a score only counts as visible when the owner shows it', () {
      expect(person('a', correct: 50).scoreVisible, isFalse);
      expect(person('a', show: true).scoreVisible, isFalse);
      expect(person('a', show: true, correct: 50).scoreVisible, isTrue);
    });
  });

  group('models', () {
    test('group lists the owner first, then members by join time', () {
      final group = StudyGroup.fromJson({
        'id': 'g1',
        'name': 'Nhóm sáng',
        'ownerUid': 'owner',
        'code': 'ABCD23',
        'memberUids': ['late', 'owner', 'early'],
        'members': {
          'owner': {
            'name': 'Owner',
            'joinedAt': Timestamp.fromMillisecondsSinceEpoch(1),
          },
          'late': {
            'name': 'Late',
            'joinedAt': Timestamp.fromMillisecondsSinceEpoch(30),
          },
          'early': {
            'name': 'Early',
            'joinedAt': Timestamp.fromMillisecondsSinceEpoch(20),
          },
        },
      });
      expect(group.orderedMemberUids, ['owner', 'early', 'late']);
      expect(group.isOwner('owner'), isTrue);
      expect(group.isOwner('late'), isFalse);
      expect(group.isMember('early'), isTrue);
      expect(group.isMember('stranger'), isFalse);
      expect(group.memberName('late'), 'Late');
      expect(group.memberName('stranger'), 'Thành viên');
      expect(group.isFull, isFalse);
    });

    test('blank stored names fall back to a member label', () {
      final group = StudyGroup.fromJson({
        'id': 'g1',
        'name': 'Nhóm sáng',
        'ownerUid': 'owner',
        'code': '123456',
        'memberUids': ['owner', 'blank', 'space'],
        'members': {
          'owner': {'name': 'Owner'},
          'blank': {'name': ''},
          'space': {'name': '   '},
        },
      });
      expect(group.memberName('blank'), 'Thành viên');
      expect(group.memberName('space'), 'Thành viên');
      expect(group.memberName('owner'), 'Owner');
      expect(groupMemberName(null), 'Thành viên');
    });

    test('profile name skips blank candidates', () {
      expect(
        resolveGroupProfileName(
          profileName: '',
          authName: '  ',
          email: 'duc@example.com',
        ),
        'duc',
      );
      expect(
        resolveGroupProfileName(profileName: 'Duc', authName: ''),
        'Duc',
      );
      expect(resolveGroupProfileName(email: '@example.com'), 'Thành viên');
    });

    test('round parses section/status and labels the range', () {
      final round = GroupRound.fromJson({
        'id': 'r1',
        'testId': 'T03',
        'section': 'listening',
        'qStart': 32,
        'qEnd': 70,
        'status': 'running',
        'leaderAudio': true,
      });
      expect(round.section, ExamSection.listening);
      expect(round.status, RoundStatus.running);
      expect(round.isOpen, isTrue);
      expect(round.isFullSection, isFalse);
      expect(round.label, 'T03 · Listening · câu 32–70');
      expect(round.copyWith(qStart: 1, qEnd: 100).isFullSection, isTrue);
      expect(round.copyWith(status: RoundStatus.closed).isOpen, isFalse);
    });

    test('participant defaults: own audio, joined, score hidden', () {
      final p = RoundParticipant.fromJson({'uid': 'u'});
      expect(p.audioMode, AudioRole.own);
      expect(p.status, ParticipantStatus.joined);
      expect(p.showScore, isFalse);
      expect(p.submitted, isFalse);
    });
  });
}
