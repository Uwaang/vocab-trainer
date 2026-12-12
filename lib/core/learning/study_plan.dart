import 'dart:math';

import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/learning/daily_plan_entity.dart';
import 'package:flutter_app/common/data/entity/learning/review_log_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/example_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/sense_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/word_entity.dart';
import 'package:flutter_app/common/data/enum/question_kind.dart';
import 'package:flutter_app/core/learning/example_picker.dart';
import 'package:flutter_app/core/learning/srs_scheduler.dart';
import 'package:flutter_app/core/learning/study_day.dart';
import 'package:flutter_app/core/learning/wordbook_index.dart';

abstract final class PlanRules {
  static const reviewCap = 200;

  /// More due reviews than this halves the new quota.
  static const halveNewAbove = 100;

  /// This many due reviews or more stops new senses for the day.
  static const stopNewAt = 200;

  static const sessionSize = 20;

  /// Correct reviews after which meaning-only questions may appear.
  static const meaningQuestionAfter = 3;
  static const meaningQuestionChance = 0.2;
}

/// Fixes the quotas of [studyDay] from the reviews due when the day is first opened.
DailyPlanEntity planDay({required String studyDay, required int dailyNewQuota, required int dueCount}) {
  final newQuota = dueCount >= PlanRules.stopNewAt
      ? 0
      : dueCount > PlanRules.halveNewAbove
      ? dailyNewQuota ~/ 2
      : dailyNewQuota;
  return DailyPlanEntity(studyDay: studyDay, newQuota: newQuota, reviewCap: PlanRules.reviewCap, dueAtStart: dueCount);
}

/// Cards in [index] that are due before the end of the study day containing [now].
int countDue(Iterable<CardStateEntity> cards, WordbookIndex index, DateTime now) {
  final end = StudyDay.endOf(now);
  return cards.where((c) => index.senseById.containsKey(c.senseId) && c.due.isBefore(end)).length;
}

/// What has been studied so far today, from today's logs.
class TodayProgress {
  const TodayProgress({this.reviewsDone = 0, this.newStarted = 0, this.studiedLemmas = const {}});

  factory TodayProgress.fromLogs(Iterable<ReviewLogEntity> todayLogs, WordbookIndex index) {
    var reviews = 0;
    var fresh = 0;
    final lemmas = <String>{};
    for (final log in todayLogs.where((l) => l.countsForSchedule)) {
      if (log.wasNew) {
        fresh++;
      } else {
        reviews++;
      }
      final lemma = index.senseById[log.senseId]?.lemma;
      if (lemma != null) lemmas.add(lemma);
    }
    return TodayProgress(reviewsDone: reviews, newStarted: fresh, studiedLemmas: lemmas);
  }

  final int reviewsDone;
  final int newStarted;

  /// Words studied today; their other senses wait until tomorrow.
  final Set<String> studiedLemmas;

  int get total => reviewsDone + newStarted;
}

class StudyCandidate {
  const StudyCandidate({required this.word, required this.sense, this.card});

  final WordEntity word;
  final SenseEntity sense;

  /// Null for a sense that has never been studied.
  final CardStateEntity? card;

  bool get isNew => card == null;
}

/// Everything that can still be studied today, in the order it should be studied.
class Availability {
  const Availability({required this.reviews, required this.fresh});

  final List<StudyCandidate> reviews;
  final List<StudyCandidate> fresh;

  bool get isEmpty => reviews.isEmpty && fresh.isEmpty;
  int get total => reviews.length + fresh.length;
}

/// Due reviews (least likely to be remembered first) and new senses (rank order) that fit
/// today's plan, with at most one sense per word per day.
Availability availableToday({
  required WordbookIndex index,
  required Map<String, CardStateEntity> cards,
  required DailyPlanEntity plan,
  required TodayProgress progress,
  required int startBand,
  required Set<String> manualIncludeSenseIds,
  required DateTime now,
  required SrsScheduler scheduler,
}) {
  final end = StudyDay.endOf(now);
  final taken = {...progress.studiedLemmas};

  final due = cards.values.where((c) => c.due.isBefore(end) && index.senseById.containsKey(c.senseId)).toList()
    ..sort((a, b) {
      final byRecall = scheduler.retrievability(a, now).compareTo(scheduler.retrievability(b, now));
      return byRecall != 0 ? byRecall : a.due.compareTo(b.due);
    });
  final reviewRoom = max(0, plan.reviewCap - progress.reviewsDone);
  final reviews = <StudyCandidate>[];
  for (final card in due) {
    if (reviews.length >= reviewRoom) break;
    final sense = index.senseById[card.senseId]!;
    if (!taken.add(sense.lemma)) continue;
    reviews.add(StudyCandidate(word: index.wordByLemma[sense.lemma]!, sense: sense, card: card));
  }

  final newRoom = max(0, plan.newQuota - progress.newStarted);
  final fresh = <StudyCandidate>[];
  for (final word in index.words) {
    if (fresh.length >= newRoom) break;
    if (taken.contains(word.lemma)) continue;
    final sense = word.senses
        .where((s) => !cards.containsKey(s.id) && (word.band >= startBand || manualIncludeSenseIds.contains(s.id)))
        .firstOrNull;
    if (sense == null) continue;
    taken.add(word.lemma);
    fresh.add(StudyCandidate(word: word, sense: sense));
  }
  return Availability(reviews: reviews, fresh: fresh);
}

/// One question in a session.
class QueueItem {
  const QueueItem({
    required this.word,
    required this.sense,
    required this.kind,
    this.example,
    this.card,
    this.isRetry = false,
  });

  final WordEntity word;
  final SenseEntity sense;
  final QuestionKind kind;

  /// The sentence for [QuestionKind.example] questions.
  final ExampleEntity? example;
  final CardStateEntity? card;

  /// End-of-session repeat of a wrong answer; it does not affect scheduling.
  final bool isRetry;

  bool get isNew => card == null && !isRetry;

  /// The text the learner must type.
  String get answer => example?.answer ?? word.lemma;

  QueueItem asRetry(ExampleEntity example) =>
      QueueItem(word: word, sense: sense, kind: QuestionKind.example, example: example, card: card, isRetry: true);
}

/// Takes up to [size] candidates, spreading new senses evenly among reviews.
List<QueueItem> buildSession(Availability availability, {required Random random, int size = PlanRules.sessionSize}) {
  final reviews = availability.reviews;
  final fresh = availability.fresh;
  final merged = <StudyCandidate>[];
  var r = 0;
  var f = 0;
  while (merged.length < size && (r < reviews.length || f < fresh.length)) {
    final takeReview = f >= fresh.length || (r < reviews.length && r * fresh.length <= f * reviews.length);
    merged.add(takeReview ? reviews[r++] : fresh[f++]);
  }
  return [
    for (final candidate in merged) _question(candidate, random),
  ];
}

QueueItem _question(StudyCandidate candidate, Random random) {
  final card = candidate.card;
  final meaningOnly =
      card != null && card.successfulReviews >= PlanRules.meaningQuestionAfter && random.nextDouble() < PlanRules.meaningQuestionChance;
  if (meaningOnly || candidate.sense.examples.isEmpty) {
    return QueueItem(word: candidate.word, sense: candidate.sense, kind: QuestionKind.meaning, card: card);
  }
  return QueueItem(
    word: candidate.word,
    sense: candidate.sense,
    kind: QuestionKind.example,
    example: pickExample(candidate.sense, seenAt: card?.exampleSeenAt ?? const {}, lastExampleId: card?.lastExampleId),
    card: card,
  );
}
