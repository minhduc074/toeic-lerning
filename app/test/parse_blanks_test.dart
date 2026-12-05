import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/features/practice/passage_widgets.dart';

String render(List<TextPiece> ps) => ps
    .map(
      (p) => switch (p) {
        PlainPiece(:final text) => text,
        BlankPiece(:final qno) => '[$qno]',
      },
    )
    .join();

void main() {
  test('P5 dashes become the single blank, spacing kept', () {
    expect(
      render(parseBlanks('at 6:00 P.M., ------ which attendees', [101])),
      'at 6:00 P.M., [101] which attendees',
    );
  });

  test('P6 numbered blanks in several notations', () {
    expect(
      render(
        parseBlanks('A --131-- b (132) c [133] d ---134---', [
          131,
          132,
          133,
          134,
        ]),
      ),
      'A [131] b [132] c [133] d [134]',
    );
  });

  test('P6 unnumbered dashes map to questions in order', () {
    expect(
      render(parseBlanks('x ------ y ------ z', [135, 136])),
      'x [135] y [136] z',
    );
  });

  test('numbers outside the group stay text', () {
    expect(render(parseBlanks('Call (555) now', [131])), 'Call (555) now');
  });
}
