import 'dart:math';

import 'package:flutter/foundation.dart';

enum GradeOutcome { correct, nearMiss, wrong }

/// Grades typed answers: case and spacing are ignored, spelling must be exact.
abstract final class AnswerGrader {
  /// Answers shorter than this never count as near misses.
  static const nearMissMinLength = 4;
  static const nearMissMaxDistance = 2;
  static const maxHints = 3;

  static GradeOutcome grade({required String input, required String answer}) {
    final given = normalize(input);
    final expected = normalize(answer);
    if (given == expected) return GradeOutcome.correct;
    if (given.isEmpty || expected.length < nearMissMinLength) return GradeOutcome.wrong;
    return distance(given, expected) <= nearMissMaxDistance ? GradeOutcome.nearMiss : GradeOutcome.wrong;
  }

  static String normalize(String text) => text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp('[‘’ʼ]'), "'");

  /// The first [count] letters of [answer], used as a hint.
  static String hint(String answer, int count) => answer.substring(0, min(count, answer.length));

  /// Works out the next hint from what the learner has typed so far.
  ///
  /// Spelling slips are located and marked without touching the input; pressing again on the same
  /// input names the letters that belong there (it never types them in). The right word in another
  /// form gets a form hint, then its ending. Input far from the answer falls back to filling in
  /// leading letters, at most up to the second-to-last one. [previous] is the last hint shown.
  static HintStep nextHint({
    required String input,
    required String answer,
    int revealed = 0,
    Iterable<String> forms = const [],
    HintStep? previous,
  }) {
    final given = normalize(input);
    final expected = normalize(answer);
    if (given == expected) {
      return HintStep(kind: HintKind.alreadyCorrect, revealed: revealed, input: given, charged: false);
    }
    final again = previous != null && previous.input == given && given.isNotEmpty;
    if (again) {
      switch (previous.kind) {
        case HintKind.located:
          return previous.copyWith(kind: HintKind.letterTold, charged: true);
        case HintKind.wordForm:
          return _ending(input, expected, revealed);
        case HintKind.letterTold || HintKind.formEnding:
          // Everything there is to say about this input has been said.
          return previous.copyWith(charged: false);
        case _:
          break;
      }
    }
    if (given.isNotEmpty && forms.map(normalize).contains(given)) {
      return HintStep(kind: HintKind.wordForm, revealed: revealed, input: given);
    }
    final errors = spellingErrors(input: input, answer: answer);
    final edits = distance(given, expected);
    if (given.isNotEmpty && edits <= max(1, expected.length ~/ 3)) {
      return HintStep(kind: HintKind.located, revealed: revealed, input: given, errors: errors);
    }
    return _leadingLetters(given, expected, revealed);
  }

  /// Marks the spelling slips in [input] without spending a hint, for a near miss on submit.
  static HintStep locate({required String input, required String answer, int revealed = 0}) => HintStep(
    kind: HintKind.located,
    revealed: revealed,
    input: normalize(input),
    errors: spellingErrors(input: input, answer: answer),
    charged: false,
  );

  static HintStep _ending(String input, String expected, int revealed) {
    final given = normalize(input);
    final kept = commonPrefixLength(given, expected);
    // Irregular forms share too little to name an ending without giving the word away.
    if (kept < 2) return _leadingLetters(given, expected, revealed);
    // The answer plus extra letters (a plural for a singular): mark the extra letters instead.
    if (kept == expected.length) {
      return HintStep(
        kind: HintKind.located,
        revealed: revealed,
        input: given,
        errors: spellingErrors(input: input, answer: expected),
      );
    }
    final lead = input.length - input.trimLeft().length;
    final body = input.trim();
    final errors = [
      if (kept < body.length)
        SpellingError(kind: SpellingErrorKind.wrong, start: lead + kept, end: lead + body.length, letters: expected.substring(kept))
      else
        SpellingError(kind: SpellingErrorKind.missing, start: lead + kept, end: lead + kept, letters: expected.substring(kept)),
    ];
    return HintStep(
      kind: HintKind.formEnding,
      revealed: revealed,
      input: given,
      kept: kept,
      ending: expected.substring(kept),
      errors: errors,
    );
  }

  static HintStep _leadingLetters(String given, String expected, int revealed) {
    final kept = commonPrefixLength(given, expected);
    final floor = max(kept, revealed);
    if (floor >= expected.length - 1) {
      return HintStep(kind: HintKind.lastLetter, revealed: max(revealed, expected.length - 1), kept: kept, input: given);
    }
    final typedOnlyCorrect = given.length == kept;
    final kind = switch ((typedOnlyCorrect, kept)) {
      (true, 0) => HintKind.firstLetter,
      (true, _) => HintKind.nextLetter,
      (false, 0) => HintKind.wrongStart,
      (false, _) => HintKind.keptPrefix,
    };
    return HintStep(kind: kind, revealed: floor + 1, kept: kept, input: given);
  }

  /// Where [input] differs from [answer], in positions of [input] as typed.
  ///
  /// Follows one cheapest edit path (substitutions, missing and extra letters, swapped neighbours)
  /// and merges neighbouring slips of the same kind into one.
  static List<SpellingError> spellingErrors({required String input, required String answer}) {
    final lead = input.length - input.trimLeft().length;
    final a = input.trim().toLowerCase().replaceAll(RegExp('[‘’ʼ]'), "'");
    final b = normalize(answer);
    final rows = _table(a, b);
    final found = <SpellingError>[];
    var i = a.length;
    var j = b.length;
    while (i > 0 || j > 0) {
      final here = rows[i][j];
      if (i > 0 && j > 0 && a[i - 1] == b[j - 1] && here == rows[i - 1][j - 1]) {
        i--;
        j--;
      } else if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1] && here == rows[i - 2][j - 2] + 1) {
        found.add(SpellingError(kind: SpellingErrorKind.swapped, start: i - 2, end: i, letters: b.substring(j - 2, j)));
        i -= 2;
        j -= 2;
      } else if (i > 0 && j > 0 && here == rows[i - 1][j - 1] + 1) {
        found.add(SpellingError(kind: SpellingErrorKind.wrong, start: i - 1, end: i, letters: b[j - 1]));
        i--;
        j--;
      } else if (i > 0 && here == rows[i - 1][j] + 1) {
        found.add(SpellingError(kind: SpellingErrorKind.extra, start: i - 1, end: i, letters: ''));
        i--;
      } else {
        found.add(SpellingError(kind: SpellingErrorKind.missing, start: i, end: i, letters: b[j - 1]));
        j--;
      }
    }
    final merged = <SpellingError>[];
    for (final error in found.reversed) {
      final last = merged.isEmpty ? null : merged.last;
      if (last != null && last.kind == error.kind && last.kind != SpellingErrorKind.swapped && last.end == error.start) {
        merged[merged.length - 1] = SpellingError(
          kind: last.kind,
          start: last.start,
          end: error.end,
          letters: last.letters + error.letters,
        );
      } else {
        merged.add(error);
      }
    }
    return [
      for (final e in merged) SpellingError(kind: e.kind, start: e.start + lead, end: e.end + lead, letters: e.letters),
    ];
  }

  /// How many leading characters [a] and [b] share.
  static int commonPrefixLength(String a, String b) {
    final limit = min(a.length, b.length);
    var i = 0;
    while (i < limit && a[i] == b[i]) {
      i++;
    }
    return i;
  }

  /// Optimal string alignment distance (Damerau-Levenshtein with adjacent swaps).
  static int distance(String a, String b) => _table(a, b)[a.length][b.length];

  static List<List<int>> _table(String a, String b) {
    final rows = List.generate(a.length + 1, (i) => List<int>.filled(b.length + 1, 0));
    for (var i = 0; i <= a.length; i++) {
      rows[i][0] = i;
    }
    for (var j = 0; j <= b.length; j++) {
      rows[0][j] = j;
    }
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        var value = min(min(rows[i - 1][j] + 1, rows[i][j - 1] + 1), rows[i - 1][j - 1] + cost);
        if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
          value = min(value, rows[i - 2][j - 2] + 1);
        }
        rows[i][j] = value;
      }
    }
    return rows;
  }
}

/// What a hint told the learner, based on what they had typed.
enum HintKind {
  /// Nothing typed: the first letter is filled in.
  firstLetter,

  /// What was typed is right so far: the next letter is added.
  nextLetter,

  /// Far off, but the start is right: the wrong part is replaced by the next letter.
  keptPrefix,

  /// Far off from the first letter: the first letter is filled in.
  wrongStart,

  /// Only the last letter is missing; it is never filled in.
  lastLetter,

  /// Close to the answer: the slips are marked in the field, nothing is changed.
  located,

  /// The same input again after [located]: the letters that belong there are named.
  letterTold,

  /// The right word in another form: nothing is revealed, the learner is told to change the form.
  wordForm,

  /// The same form again after [wordForm]: the ending is named and the part to change is marked.
  formEnding,

  /// What was typed is already the answer; no hint is used.
  alreadyCorrect,
}

enum SpellingErrorKind { wrong, missing, extra, swapped }

/// One slip in the typed text: [start]..[end] in the input as typed ([start] == [end] for a gap).
@immutable
class SpellingError {
  const SpellingError({required this.kind, required this.start, required this.end, required this.letters});

  final SpellingErrorKind kind;
  final int start;
  final int end;

  /// The letters of the answer that belong here (empty for extra letters).
  final String letters;

  /// Where the cursor goes to fix this slip: after it, so backspace removes the wrong letters.
  int get cursor => end;

  @override
  bool operator ==(Object other) =>
      other is SpellingError && other.kind == kind && other.start == start && other.end == end && other.letters == letters;

  @override
  int get hashCode => Object.hash(kind, start, end, letters);

  @override
  String toString() => 'SpellingError($kind, $start-$end, "$letters")';
}

class HintStep {
  const HintStep({
    required this.kind,
    required this.revealed,
    this.input = '',
    this.kept = 0,
    this.errors = const [],
    this.ending = '',
    this.charged = true,
  });

  final HintKind kind;

  /// Leading letters of the answer now given away; the field is set to them when [fillsField].
  final int revealed;

  /// The normalized input this hint was worked out from.
  final String input;

  /// Leading letters of the input that matched the answer.
  final int kept;

  /// Slips to mark in the field; the cursor goes to the first one.
  final List<SpellingError> errors;

  /// The answer's ending, for [HintKind.formEnding].
  final String ending;

  /// Whether this step counts against the hint allowance.
  final bool charged;

  /// Whether the answer field is replaced by the first [revealed] letters of the answer.
  bool get fillsField => switch (kind) {
    HintKind.firstLetter || HintKind.nextLetter || HintKind.keptPrefix || HintKind.wrongStart || HintKind.lastLetter => true,
    _ => false,
  };

  HintStep copyWith({HintKind? kind, bool? charged}) => HintStep(
    kind: kind ?? this.kind,
    revealed: revealed,
    input: input,
    kept: kept,
    errors: errors,
    ending: ending,
    charged: charged ?? this.charged,
  );
}
