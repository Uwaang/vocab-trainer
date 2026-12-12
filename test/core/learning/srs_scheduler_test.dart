import 'package:flutter_app/common/data/enum/review_rating.dart';
import 'package:flutter_app/core/learning/srs_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final scheduler = SrsScheduler(enableFuzzing: false);
  final now = DateTime.utc(2026, 3, 10, 12);

  test('a new card goes straight to whole-day review intervals', () {
    final card = scheduler.review(senseId: 'a:b', card: null, rating: ReviewRating.good, now: now);
    expect(card.senseId, 'a:b');
    expect(card.fsrsState, 2);
    expect(card.due.difference(now).inDays, greaterThanOrEqualTo(1));
    expect(card.reps, 1);
    expect(card.successfulReviews, 1);
    expect(card.due.isUtc, isTrue);
  });

  test('again schedules at least a day later and counts a lapse', () {
    var card = scheduler.review(senseId: 'a:b', card: null, rating: ReviewRating.good, now: now);
    final later = card.due;
    card = scheduler.review(senseId: 'a:b', card: card, rating: ReviewRating.good, now: later);
    expect(card.successfulReviews, 2);
    final failed = scheduler.review(senseId: 'a:b', card: card, rating: ReviewRating.again, now: card.due);
    expect(failed.lapses, 1);
    expect(failed.successfulReviews, 0);
    expect(failed.due.difference(card.due).inHours, greaterThanOrEqualTo(24));
  });

  test('good grows the interval more than hard', () {
    final first = scheduler.review(senseId: 'a:b', card: null, rating: ReviewRating.good, now: now);
    final good = scheduler.review(senseId: 'a:b', card: first, rating: ReviewRating.good, now: first.due);
    final hard = scheduler.review(senseId: 'a:b', card: first, rating: ReviewRating.hard, now: first.due);
    expect(good.due.isAfter(hard.due), isTrue);
  });

  test('retrievability falls over time and is 0 for incomplete cards', () {
    final card = scheduler.review(senseId: 'a:b', card: null, rating: ReviewRating.good, now: now);
    final soon = scheduler.retrievability(card, now.add(const Duration(days: 1)));
    final late = scheduler.retrievability(card, now.add(const Duration(days: 30)));
    expect(soon, greaterThan(late));
    expect(scheduler.retrievability(card.copyWith(stability: null), now), 0);
  });
}
