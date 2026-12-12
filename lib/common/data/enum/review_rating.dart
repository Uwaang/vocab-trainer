/// How well a scheduled question was answered. Easy is intentionally not used.
enum ReviewRating {
  /// Wrong answer.
  again,

  /// Correct after a hint or a near-miss retry.
  hard,

  /// Correct on the first try without help.
  good,
}
