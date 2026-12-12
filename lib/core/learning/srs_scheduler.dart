import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/enum/review_rating.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

/// FSRS with whole-day intervals: no learning or relearning steps, because wrong answers are
/// re-asked at the end of the session instead.
class SrsScheduler {
  SrsScheduler({double desiredRetention = 0.9, bool enableFuzzing = true})
    : _scheduler = fsrs.Scheduler(
        desiredRetention: desiredRetention,
        learningSteps: const [],
        relearningSteps: const [],
        enableFuzzing: enableFuzzing,
      );

  final fsrs.Scheduler _scheduler;

  /// Applies [rating] to [card], or to a new card for [senseId] when [card] is null.
  CardStateEntity review({
    required String senseId,
    required CardStateEntity? card,
    required ReviewRating rating,
    required DateTime now,
  }) {
    final nowUtc = now.toUtc();
    final previous = card == null ? null : _toFsrs(card);
    final result = _scheduler.reviewCard(previous ?? fsrs.Card(cardId: 0, due: nowUtc), _rating(rating), reviewDateTime: nowUtc);
    final next = result.card;
    final lapsed = rating == ReviewRating.again && card != null && card.fsrsState == fsrs.State.review.value;
    final base = card ?? CardStateEntity(senseId: senseId, fsrsState: next.state.value, due: next.due, updatedAt: nowUtc);
    return base.copyWith(
      fsrsState: next.state.value,
      step: next.step,
      stability: next.stability,
      difficulty: next.difficulty,
      due: next.due.toUtc(),
      lastReview: nowUtc,
      reps: base.reps + 1,
      lapses: base.lapses + (lapsed ? 1 : 0),
      successfulReviews: rating == ReviewRating.again ? 0 : base.successfulReviews + 1,
      updatedAt: nowUtc,
    );
  }

  /// Probability of recalling [card] at [now], 0 for a card never reviewed.
  double retrievability(CardStateEntity card, DateTime now) {
    final converted = _toFsrs(card);
    if (converted == null) return 0;
    return _scheduler.getCardRetrievability(converted, currentDateTime: now.toUtc());
  }

  /// Returns null for incomplete data; such a card is treated as new.
  fsrs.Card? _toFsrs(CardStateEntity card) {
    if (card.stability == null || card.difficulty == null || card.lastReview == null) return null;
    final state = fsrs.State.values.where((s) => s.value == card.fsrsState).firstOrNull ?? fsrs.State.review;
    return fsrs.Card(
      cardId: 0,
      state: state,
      step: state == fsrs.State.review ? null : card.step ?? 0,
      stability: card.stability,
      difficulty: card.difficulty,
      due: card.due.toUtc(),
      lastReview: card.lastReview!.toUtc(),
    );
  }

  static fsrs.Rating _rating(ReviewRating rating) => switch (rating) {
    ReviewRating.again => fsrs.Rating.again,
    ReviewRating.hard => fsrs.Rating.hard,
    ReviewRating.good => fsrs.Rating.good,
  };
}
