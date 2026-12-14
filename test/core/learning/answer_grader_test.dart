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

  group('AnswerGrader.spellingErrors', () {
    List<SpellingError> errors(String input) => AnswerGrader.spellingErrors(input: input, answer: 'absorbed');

    test('finds a wrong, a missing, an extra and a swapped letter where they were typed', () {
      expect(errors('absorved'), [const SpellingError(kind: SpellingErrorKind.wrong, start: 5, end: 6, letters: 'b')]);
      expect(errors('absrbed'), [const SpellingError(kind: SpellingErrorKind.missing, start: 3, end: 3, letters: 'o')]);
      expect(errors('abssorbed'), [const SpellingError(kind: SpellingErrorKind.extra, start: 2, end: 3, letters: '')]);
      expect(errors('abosrbed'), [const SpellingError(kind: SpellingErrorKind.swapped, start: 2, end: 4, letters: 'so')]);
    });

    test('positions count leading spaces and ignore case', () {
      expect(errors('  ABSORVED'), [const SpellingError(kind: SpellingErrorKind.wrong, start: 7, end: 8, letters: 'b')]);
    });

    test('neighbouring slips of one kind merge', () {
      expect(errors('absorbxx'), [const SpellingError(kind: SpellingErrorKind.wrong, start: 6, end: 8, letters: 'ed')]);
      expect(errors('absorb'), [const SpellingError(kind: SpellingErrorKind.missing, start: 6, end: 6, letters: 'ed')]);
    });
  });

  group('AnswerGrader.nextHint', () {
    HintStep next(String input, {int revealed = 0, HintStep? previous}) => AnswerGrader.nextHint(
      input: input,
      answer: 'absorbed',
      revealed: revealed,
      forms: const ['absorb', 'absorbs', 'absorbing', 'absorbed'],
      previous: previous,
    );

    test('an empty field gets the first letter', () {
      final step = next('');
      expect(step.kind, HintKind.firstLetter);
      expect(step.revealed, 1);
      expect(step.fillsField, isTrue);
    });

    test('a slip is marked first, then its letter is named, and the input is never changed', () {
      final located = next('absorved');
      expect(located.kind, HintKind.located);
      expect(located.fillsField, isFalse);
      expect(located.errors.single.cursor, 6);
      final told = next('absorved', previous: located);
      expect(told.kind, HintKind.letterTold);
      expect(told.fillsField, isFalse);
      expect(told.errors.single.letters, 'b');
      expect(told.charged, isTrue);
      // Nothing more to say about the same input; it costs nothing.
      expect(next('absorved', previous: told).charged, isFalse);
      // A changed input is located afresh.
      expect(next('absorbex', previous: told).kind, HintKind.located);
    });

    test('a near miss on submit is marked without spending a hint', () {
      final step = AnswerGrader.locate(input: 'absrbed', answer: 'absorbed');
      expect(step.kind, HintKind.located);
      expect(step.charged, isFalse);
      expect(next('absrbed', previous: step).kind, HintKind.letterTold);
    });

    test('the right word in another form gets a form hint, then its ending', () {
      final form = next('Absorbing');
      expect(form.kind, HintKind.wordForm);
      expect(form.errors, isEmpty);
      final ending = next('absorbing', previous: form);
      expect(ending.kind, HintKind.formEnding);
      expect(ending.ending, 'ed');
      expect(ending.errors.single, const SpellingError(kind: SpellingErrorKind.wrong, start: 6, end: 9, letters: 'ed'));
    });

    test('a longer form of the answer gets its extra letters marked, not an empty ending', () {
      final form = AnswerGrader.nextHint(input: 'absorbeds', answer: 'absorbed', forms: const ['absorbeds']);
      expect(form.kind, HintKind.wordForm);
      final step = AnswerGrader.nextHint(input: 'absorbeds', answer: 'absorbed', forms: const ['absorbeds'], previous: form);
      expect(step.kind, HintKind.located);
      expect(step.errors.single, const SpellingError(kind: SpellingErrorKind.extra, start: 8, end: 9, letters: ''));
    });

    test('input far from the answer falls back to leading letters', () {
      expect(next('xyz').kind, HintKind.wrongStart);
      final kept = next('abzzzzzz');
      expect(kept.kind, HintKind.keptPrefix);
      expect(kept.revealed, 3);
      expect(next('x', revealed: 3).revealed, 4);
    });

    test('leading letters never include the last one', () {
      final step = next('', revealed: 7);
      expect(step.kind, HintKind.lastLetter);
      expect(step.revealed, 7);
    });

    test('an already correct answer costs nothing', () {
      final done = next(' ABSORBED ');
      expect(done.kind, HintKind.alreadyCorrect);
      expect(done.charged, isFalse);
    });
  });
}
