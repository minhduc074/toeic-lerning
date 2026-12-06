import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/admin/admin_utils.dart';
import 'package:toeic_app/admin/editor_draft.dart';
import 'package:toeic_app/core/firebase/admin_repository.dart';
import 'package:toeic_app/core/models/question_group.dart';

void main() {
  test('editor draft round-trips nested group content for Firestore', () {
    final explanationUpdatedAt = DateTime.utc(2026, 1, 2, 3, 4, 5);
    final group = QuestionGroup(
      id: 't01-p5-q101',
      part: 5,
      status: GroupStatus.draft,
      transcriptVi: 'Bản dịch transcript cần giữ lại',
      explanationStatus: ExplanationStatus.reviewed,
      explanationModel: 'qwen3:8b',
      explanationUpdatedAt: explanationUpdatedAt,
      questions: [
        Question(
          no: 101,
          prompt: 'The report ---- tomorrow.',
          options: const [
            QuestionOption(key: 'A', text: 'publishes'),
            QuestionOption(key: 'B', text: 'will publish'),
            QuestionOption(key: 'C', text: 'was published'),
            QuestionOption(key: 'D', text: 'publishing'),
          ],
          answer: 'C',
          explanationVi: 'Câu bị động quá khứ.',
          vocab: const [VocabItem(word: 'report', meaningVi: 'báo cáo')],
          tags: const ['grammar:passive'],
        ),
      ],
      source: const GroupSource(
        kind: SourceKind.test,
        testId: 'E26-T01',
        qStart: 101,
        qEnd: 101,
      ),
      recut: const {'start': 12.5, 'end': 18.0, 'note': 'clip bị cụt'},
    );

    final draft = GroupDraft.fromGroup(group);
    final rebuilt = draft.toGroup();
    expect(rebuilt.questions.single.options, hasLength(4));
    expect(rebuilt.questions.single.vocab.single.word, 'report');
    expect(rebuilt.transcriptVi, group.transcriptVi);
    expect(rebuilt.explanationStatus, ExplanationStatus.reviewed);
    expect(rebuilt.explanationModel, 'qwen3:8b');
    expect(rebuilt.explanationUpdatedAt, explanationUpdatedAt);
    expect(rebuilt.recut?['note'], 'clip bị cụt');

    // AdminRepository relies on this serialization path because Firestore
    // does not recursively encode nested freezed objects, while Timestamps
    // must remain Firestore-native values rather than JSON text.
    final plain = serializeGroupForFirestore(rebuilt);
    final q = (plain['questions'] as List).single as Map<String, dynamic>;
    expect((q['options'] as List).first['text'], 'publishes');
    expect((q['vocab'] as List).single['meaningVi'], 'báo cáo');
    expect(
      (plain['explanationUpdatedAt'] as Timestamp)
          .toDate()
          .millisecondsSinceEpoch,
      explanationUpdatedAt.millisecondsSinceEpoch,
    );
    draft.dispose();
  });

  test('content warnings catch missing listening media and bad counts', () {
    final bad = QuestionGroup(
      id: 't01-p3-q032-034',
      part: 3,
      questions: [
        Question(no: 32, prompt: 'What are they doing?', answer: 'A'),
      ],
    );
    final warnings = contentWarnings(bad);
    expect(warnings.any((w) => w.contains('3 câu/group')), isTrue);
    expect(warnings.any((w) => w.contains('thiếu audio')), isTrue);
    expect(warnings.any((w) => w.contains('Thiếu transcript')), isTrue);
  });

  test('M7 content helpers detect missing transcript and explanations', () {
    final group = QuestionGroup(
      id: 't01-p3-q032-034',
      part: 3,
      transcript: 'W: Hello',
      questions: [
        Question(
          no: 32,
          prompt: 'What is the problem?',
          answer: 'A',
          explanation: 'English only',
        ),
      ],
    );

    expect(missingTranscriptEn(group), isFalse);
    expect(missingTranscriptVi(group), isTrue);
    expect(missingExplanationContent(group), isTrue);
    expect(hasExplanationReviewContent(group), isTrue);

    final complete = QuestionGroup(
      id: group.id,
      part: 3,
      transcript: 'W: Hello',
      transcriptVi: 'W: Xin chào',
      questions: [
        Question(
          no: 32,
          prompt: 'What is the problem?',
          answer: 'A',
          explanation: 'English',
          explanationVi: 'Tiếng Việt',
        ),
      ],
    );
    expect(missingTranscriptVi(complete), isFalse);
    expect(missingExplanationContent(complete), isFalse);
  });

  test('validateDraft rejects duplicate numbers and invalid P2 answer', () {
    final draft = GroupDraft.create(part: 2);
    final second = QuestionDraft(no: 1, answer: 'D');
    draft.questions.add(second);
    final errors = validateDraft(draft);
    expect(errors.any((e) => e.contains('Trùng số câu')), isTrue);
    expect(errors.any((e) => e.contains('A–C')), isTrue);
    draft.dispose();
  });
}
