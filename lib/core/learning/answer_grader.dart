import 'dart:math';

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
  /// [revealed] is how many leading letters earlier hints already gave away; [forms] are the
  /// target word's inflections, so typing the right word in the wrong form gets a form hint first.
  /// Letters are only ever revealed up to the second-to-last one, so a hint never gives the answer.
  static HintStep nextHint({
    required String input,
    required String answer,
    int revealed = 0,
    Iterable<String> forms = const [],
    bool formHintShown = false,
  }) {
    final given = normalize(input);
    final expected = normalize(answer);
    if (given == expected) return HintStep(kind: HintKind.alreadyCorrect, revealed: revealed);
    if (given.isNotEmpty && !formHintShown && forms.map(normalize).contains(given)) {
      return HintStep(kind: HintKind.wordForm, revealed: revealed);
    }
    final kept = commonPrefixLength(given, expected);
    if (kept == expected.length) return HintStep(kind: HintKind.tooLong, revealed: revealed, kept: kept);
    final floor = max(kept, revealed);
    if (floor >= expected.length - 1) {
      return HintStep(kind: HintKind.lastLetter, revealed: expected.length - 1, kept: kept);
    }
    final typedOnlyCorrect = given.length == kept;
    final kind = switch ((typedOnlyCorrect, kept)) {
      (true, 0) => HintKind.firstLetter,
      (true, _) => HintKind.nextLetter,
      (false, 0) => HintKind.wrongStart,
      (false, _) => HintKind.keptPrefix,
    };
    return HintStep(kind: kind, revealed: floor + 1, kept: kept);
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
  static int distance(String a, String b) {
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
    return rows[a.length][b.length];
  }
}

/// What a hint told the learner, based on what they had typed.
enum HintKind {
  /// Nothing typed: the first letter is filled in.
  firstLetter,

  /// What was typed is right so far: the next letter is added.
  nextLetter,

  /// The start is right but later letters are not: the wrong part is replaced by the next letter.
  keptPrefix,

  /// Wrong from the first letter: the first letter is filled in.
  wrongStart,

  /// The right word in another form: nothing is revealed, the learner is told to change the form.
  wordForm,

  /// The answer is typed plus extra letters.
  tooLong,

  /// Only the last letter is missing; it is never revealed.
  lastLetter,

  /// What was typed is already the answer; no hint is used.
  alreadyCorrect,
}

class HintStep {
  const HintStep({required this.kind, required this.revealed, this.kept = 0});

  final HintKind kind;

  /// Leading letters of the answer now given away; the field is set to them when this grows.
  final int revealed;

  /// Leading letters of the learner's input that matched the answer.
  final int kept;

  /// Whether this step counts against the hint allowance and the rating.
  bool get usesHint => kind != HintKind.alreadyCorrect;

  /// Whether the answer field is replaced by the first [revealed] letters of the answer.
  bool get fillsField => switch (kind) {
    HintKind.firstLetter || HintKind.nextLetter || HintKind.keptPrefix || HintKind.wrongStart || HintKind.lastLetter => true,
    HintKind.wordForm || HintKind.tooLong || HintKind.alreadyCorrect => false,
  };
}
