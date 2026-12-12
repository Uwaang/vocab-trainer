import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/learning/local_profile_entity.dart';
import 'package:flutter_app/common/data/entity/learning/review_log_entity.dart';
import 'package:flutter_app/common/data/enum/badge_id.dart';
import 'package:flutter_app/common/data/enum/league_tier.dart';
import 'package:flutter_app/common/data/enum/review_rating.dart';
import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:flutter_app/common/usecase/learning/settle_day_use_case.dart';
import 'package:flutter_app/common/usecase/learning/study_snapshot.dart';
import 'package:flutter_app/core/learning/rewards.dart';
import 'package:flutter_app/core/learning/study_day.dart';
import 'package:flutter_app/core/learning/study_plan.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'submit_answer_use_case.g.dart';

class AnswerInput {
  const AnswerInput({
    required this.item,
    required this.correct,
    required this.rating,
    this.hintsUsed = 0,
    this.nearMiss = false,
    this.responseMs = 0,
  });

  final QueueItem item;
  final bool correct;

  /// Ignored for retries.
  final ReviewRating rating;
  final int hintsUsed;
  final bool nearMiss;
  final int responseMs;
}

class AnswerResult {
  const AnswerResult({
    required this.log,
    required this.card,
    required this.goalAchieved,
    required this.newBadges,
    this.promotedTo,
  });

  final ReviewLogEntity log;
  final CardStateEntity? card;

  /// True when this answer completed today's goal.
  final bool goalAchieved;
  final Set<BadgeId> newBadges;
  final LeagueTier? promotedTo;
}

@riverpod
Future<AnswerResult> submitAnswerUseCase(Ref ref, {required AnswerInput input}) => submitAnswer(LearningDeps.of(ref), input);

/// Logs the answer, reschedules the sense, then checks the daily goal, streak, league and badges.
Future<AnswerResult> submitAnswer(LearningDeps deps, AnswerInput input) async {
  final store = await deps.store;
  final now = deps.clock().toUtc();
  final newId = deps.newId;
  final item = input.item;
  final counts = !item.isRetry;

  final profile = await store.ensureProfile(() => LocalProfileEntity(id: newId(), createdAt: now));
  final existing = await store.card(item.sense.id);
  var card = counts ? deps.scheduler.review(senseId: item.sense.id, card: existing, rating: input.rating, now: now) : existing;
  final example = item.example;
  if (card != null && example != null) {
    card = card.copyWith(exampleSeenAt: {...card.exampleSeenAt, example.id: now}, lastExampleId: example.id, updatedAt: now);
  }
  final log = ReviewLogEntity(
    id: newId(),
    profileId: profile.id,
    senseId: item.sense.id,
    exampleId: example?.id,
    kind: item.kind,
    rating: counts ? input.rating : null,
    correct: input.correct,
    countsForSchedule: counts,
    hintsUsed: input.hintsUsed,
    nearMiss: input.nearMiss,
    wasNew: counts && existing == null,
    responseMs: input.responseMs,
    xp: xpFor(countsForSchedule: counts, correct: input.correct, rating: input.rating),
    reviewedAt: now,
    studyDay: StudyDay.of(now),
  );
  await store.recordAnswer(log: log, card: card);

  var goalAchieved = false;
  if (counts) {
    final snapshot = await loadStudySnapshot(deps);
    if (snapshot.plan.goalAchievedAt == null && snapshot.availability.isEmpty && snapshot.progress.total > 0) {
      await store.savePlan(snapshot.plan.copyWith(goalAchievedAt: now, bonusXp: RewardRules.goalBonusXp));
      goalAchieved = true;
    }
  }
  final settled = await settleDay(deps);
  return AnswerResult(
    log: log,
    card: card,
    goalAchieved: goalAchieved,
    newBadges: settled.newBadges,
    promotedTo: settled.promotedTo,
  );
}
