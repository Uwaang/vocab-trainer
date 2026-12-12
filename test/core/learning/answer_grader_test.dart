import 'package:flutter_app/core/learning/answer_grader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AnswerGrader', () {
    test('ignores case, surrounding spaces and curly apostrophes', () {
      expect(AnswerGrader.grade(input: '  Absorbed ', answer: 'absorbed'), GradeOutcome.correct);
      expect(AnswerGrader.grade(input: 'one’s', answer: "one's"), GradeOutcome.correct);
    });

    test('one or two edits on answers of four letters or more is a near miss', () {
      expect(AnswerGrader.grade(input: 'absorved', answer: 'absorbed'), GradeOutcome.nearMiss);
      expect(AnswerGrader.grade(input: 'asborbed', answer: 'absorbed'), GradeOutcome.nearMiss); // swap
      expect(AnswerGrader.grade(input: 'absrbd', answer: 'absorbed'), GradeOutcome.nearMiss);
      expect(AnswerGrader.grade(input: 'abs', answer: 'absorbed'), GradeOutcome.wrong);
    });

    test('short answers and other forms are wrong, not near misses', () {
      expect(AnswerGrader.grade(input: 'bik', answer: 'bit'), GradeOutcome.wrong);
      expect(AnswerGrader.grade(input: '', answer: 'absorb'), GradeOutcome.wrong);
      expect(AnswerGrader.grade(input: 'absorbing', answer: 'absorbed'), GradeOutcome.wrong);
    });

    test('hint reveals leading letters', () {
      expect(AnswerGrader.hint('bulk', 2), 'bu');
      expect(AnswerGrader.hint('a', 2), 'a');
    });
  });
}
