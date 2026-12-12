import 'package:flutter_app/common/data/entity/learning/daily_plan_entity.dart';
import 'package:flutter_app/common/data/entity/learning/earned_badge_entity.dart';
import 'package:flutter_app/common/data/entity/learning/gamification_entity.dart';
import 'package:flutter_app/common/data/enum/badge_id.dart';
import 'package:flutter_app/common/data/enum/league_tier.dart';
import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:flutter_app/core/learning/rewards.dart';
import 'package:flutter_app/core/learning/study_day.dart';
import 'package:flutter_app/core/learning/word_status.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settle_day_use_case.g.dart';

class SettleResult {
  const SettleResult({
    required this.gamification,
    required this.streak,
    required this.weekXp,
    required this.newBadges,
    this.promotedTo,
  });

  /// Settled state; [GamificationEntity.streak] excludes today.
  final GamificationEntity gamification;

  /// Streak to show, including today once today's goal is achieved.
  final int streak;
  final int weekXp;
  final Set<BadgeId> newBadges;
  final LeagueTier? promotedTo;
}

@riverpod
Future<SettleResult> settleDayUseCase(Ref ref) => settleDay(LearningDeps.of(ref));

/// Settles streak days, league weeks and badges. Safe to call any number of times.
Future<SettleResult> settleDay(LearningDeps deps) async {
  final store = await deps.store;
  final index = await deps.wordbook;
  final now = deps.clock();
  final today = StudyDay.of(now);

  final before = await store.gamification();
  final plans = await store.plans();
  final streak = settleStreak(before, plans: plans, today: today);
  if (streak.freezeDays.isNotEmpty) {
    await store.savePlans([
      for (final day in streak.freezeDays)
        (plans[day] ?? DailyPlanEntity(studyDay: day, newQuota: 0, reviewCap: 0, dueAtStart: 0)).copyWith(freezeUsed: true),
    ]);
  }

  final logs = await store.logs();
  final byWeek = weeklyXp(answers: [for (final log in logs) (studyDay: log.studyDay, xp: log.xp)], plans: plans.values);
  final settled = settleLeague(streak.state, xpByWeek: byWeek, today: today);
  if (settled != before) await store.saveGamification(settled);

  final cards = await store.cards();
  final todayAchieved = plans[today]?.goalAchievedAt != null;
  final shownStreak = displayStreak(settled, todayAchieved: todayAchieved);
  final masteredIds = {
    for (final id in index.senseById.keys)
      if (isMastered(cards[id])) id,
  };
  final anyBandComplete = index.bands.any(
    (band) => index.words.where((w) => w.band == band).expand((w) => w.senses).every((s) => masteredIds.contains(s.id)),
  );
  final qualified = qualifiedBadges(
    BadgeInputs(
      streak: shownStreak,
      totalSenses: index.senseCount,
      masteredSenses: masteredIds.length,
      anyBandComplete: anyBandComplete,
      totalCorrect: logs.where((l) => l.correct).length,
    ),
  );
  final earned = {for (final badge in await store.badges()) badge.id};
  final newBadges = qualified.difference(earned);
  if (newBadges.isNotEmpty) {
    await store.saveBadges([for (final id in newBadges) EarnedBadgeEntity(id: id, earnedAt: now.toUtc())]);
  }

  return SettleResult(
    gamification: settled,
    streak: shownStreak,
    weekXp: byWeek[StudyDay.weekStartOf(today)] ?? 0,
    newBadges: newBadges,
    promotedTo: settled.tier.index > before.tier.index ? settled.tier : null,
  );
}
