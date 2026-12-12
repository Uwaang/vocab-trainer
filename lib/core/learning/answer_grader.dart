import 'dart:math';

enum GradeOutcome { correct, nearMiss, wrong }

/// Grades typed answers: case and spacing are ignored, spelling must be exact.
abstract final class AnswerGrader {
  /// Answers shorter than this never count as near misses.
  static const nearMissMinLength = 4;
  static const nearMissMaxDistance = 2;
  static const maxHints = 2;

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
