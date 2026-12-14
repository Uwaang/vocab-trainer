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

  group('AnswerGrader.nextHint', () {
    HintStep next(String input, {int revealed = 0, bool formHintShown = false}) => AnswerGrader.nextHint(
      input: input,
      answer: 'absorbed',
      revealed: revealed,
      forms: const ['absorb', 'absorbs', 'absorbing', 'absorbed'],
      formHintShown: formHintShown,
    );

    test('an empty field gets the first letter', () {
      final step = next('');
      expect(step.kind, HintKind.firstLetter);
      expect(step.revealed, 1);
      expect(step.fillsField, isTrue);
    });

    test('a correct start gets the next letter', () {
      final step = next('abs');
      expect(step.kind, HintKind.nextLetter);
      expect(step.revealed, 4);
    });

    test('a wrong ending keeps the matching start and adds one letter', () {
      final step = next('abzorb');
      expect(step.kind, HintKind.keptPrefix);
      expect(step.kept, 2);
      expect(step.revealed, 3);
    });

    test('a wrong first letter gets the first letter', () {
      final step = next('xyz');
      expect(step.kind, HintKind.wrongStart);
      expect(step.revealed, 1);
    });

    test('the right word in another form is told to change form before letters are revealed', () {
      final form = next('Absorbing');
      expect(form.kind, HintKind.wordForm);
      expect(form.fillsField, isFalse);
      expect(form.revealed, 0);
      final after = next('absorbing', formHintShown: true);
      expect(after.kind, HintKind.keptPrefix);
      expect(after.kept, 6);
      expect(after.revealed, 7);
    });

    test('earlier hints are never taken back', () {
      expect(next('x', revealed: 3).revealed, 4);
    });

    test('the last letter is never revealed', () {
      final step = next('absorbe');
      expect(step.kind, HintKind.lastLetter);
      expect(step.revealed, 7);
      expect(next('', revealed: 7).kind, HintKind.lastLetter);
    });

    test('extra letters after the answer and an already correct answer reveal nothing', () {
      final long = AnswerGrader.nextHint(input: 'absorbedly', answer: 'absorbed');
      expect(long.kind, HintKind.tooLong);
      expect(long.kept, 8);
      expect(long.fillsField, isFalse);
      final done = next(' ABSORBED ');
      expect(done.kind, HintKind.alreadyCorrect);
      expect(done.usesHint, isFalse);
    });
  });
}
