import 'dart:math';

import 'package:flutter_app/common/data/entity/learning/daily_plan_entity.dart';
import 'package:flutter_app/common/data/entity/learning/gamification_entity.dart';
import 'package:flutter_app/common/data/enum/badge_id.dart';
import 'package:flutter_app/common/data/enum/review_rating.dart';
import 'package:flutter_app/core/learning/study_day.dart';

/// Initial reward values; tune after real use.
abstract final class RewardRules {
  static const xpGood = 10;
  static const xpHard = 5;
  static const xpRetryCorrect = 3;
  static const goalBonusXp = 20;
  static const freezeEvery = 7;
  static const maxFreezes = 2;
  static const leagueWeeksCompared = 4;
  static const promotePercent = 110;
  static const demotePercent = 90;
}

int xpFor({required bool countsForSchedule, required bool correct, ReviewRating? rating}) {
  if (!correct) return 0;
  if (!countsForSchedule) return RewardRules.xpRetryCorrect;
  return rating == ReviewRating.good ? RewardRules.xpGood : RewardRules.xpHard;
}

/// Settles every finished study day after `lastSettledDay` up to the day before [today].
///
/// A day counts when its goal was achieved. A missed day uses a freeze when one is available,
/// otherwise the streak restarts. Returns the new state and the days on which a freeze was used.
({GamificationEntity state, Set<String> freezeDays}) settleStreak(
  GamificationEntity state, {
  required Map<String, DailyPlanEntity> plans,
  required String today,
}) {
  final yesterday = StudyDay.addDays(today, -1);
  var last = state.lastSettledDay;
  if (last == null) {
    final days = plans.keys.where((d) => d.compareTo(today) < 0).toList()..sort();
    last = days.isEmpty ? yesterday : StudyDay.addDays(days.first, -1);
  }
  var streak = state.streak;
  var best = state.bestStreak;
  var freezes = state.freezes;
  final freezeDays = <String>{};
  for (var day = StudyDay.addDays(last, 1); day.compareTo(today) < 0; day = StudyDay.addDays(day, 1)) {
    if (plans[day]?.goalAchievedAt != null) {
      streak++;
      best = max(best, streak);
      if (streak % RewardRules.freezeEvery == 0) freezes = min(RewardRules.maxFreezes, freezes + 1);
    } else if (streak > 0 && freezes > 0) {
      freezes--;
      freezeDays.add(day);
    } else {
      streak = 0;
    }
  }
  final settledTo = last.compareTo(yesterday) > 0 ? last : yesterday;
  return (
    state: state.copyWith(streak: streak, bestStreak: best, freezes: freezes, lastSettledDay: settledTo),
    freezeDays: freezeDays,
  );
}

/// The streak to show: settled days plus today once today's goal is achieved.
int displayStreak(GamificationEntity state, {required bool todayAchieved}) => state.streak + (todayAchieved ? 1 : 0);

/// Settles every finished week (Monday to Sunday) before the week of [today].
///
/// Each week's XP is compared with the average of up to four previous weeks: at least 110 %
/// promotes, below 90 % demotes. The first week has no comparison.
GamificationEntity settleLeague(GamificationEntity state, {required Map<String, int> xpByWeek, required String today}) {
  final currentWeek = StudyDay.weekStartOf(today);
  var last = state.lastSettledWeek;
  if (last == null) {
    final weeks = xpByWeek.keys.where((w) => w.compareTo(currentWeek) < 0).toList()..sort();
    last = StudyDay.addDays(weeks.isEmpty ? currentWeek : weeks.first, -7);
  }
  var tier = state.tier;
  final history = [...state.tierHistory];
  for (var week = StudyDay.addDays(last, 7); week.compareTo(currentWeek) < 0; week = StudyDay.addDays(week, 7)) {
    final xp = xpByWeek[week] ?? 0;
    final previous = history.reversed.take(RewardRules.leagueWeeksCompared).map((w) => w.xp).toList();
    double? average;
    if (previous.isNotEmpty) {
      average = previous.reduce((a, b) => a + b) / previous.length;
      if (average == 0) {
        if (xp > 0) tier = tier.promoted;
      } else if (xp * 100 >= average * RewardRules.promotePercent) {
        tier = tier.promoted;
      } else if (xp * 100 < average * RewardRules.demotePercent) {
        tier = tier.demoted;
      }
    }
    history.add(LeagueWeekEntity(weekStart: week, tier: tier, xp: xp, average: average));
    last = week;
  }
  return state.copyWith(tier: tier, tierHistory: history, lastSettledWeek: last);
}

/// Average weekly XP the current week is measured against, or null before the first settled week.
double? leagueBaseline(GamificationEntity state) {
  final previous = state.tierHistory.reversed.take(RewardRules.leagueWeeksCompared).map((w) => w.xp).toList();
  return previous.isEmpty ? null : previous.reduce((a, b) => a + b) / previous.length;
}

class BadgeInputs {
  const BadgeInputs({
    required this.streak,
    required this.totalSenses,
    required this.masteredSenses,
    required this.anyBandComplete,
    required this.totalCorrect,
  });

  final int streak;
  final int totalSenses;
  final int masteredSenses;
  final bool anyBandComplete;
  final int totalCorrect;
}

/// Every badge the inputs qualify for (already earned ones included).
Set<BadgeId> qualifiedBadges(BadgeInputs inputs) {
  bool masteredAtLeast(int percent) => inputs.totalSenses > 0 && inputs.masteredSenses * 100 >= percent * inputs.totalSenses;
  return {
    if (inputs.streak >= 7) BadgeId.streak7,
    if (inputs.streak >= 30) BadgeId.streak30,
    if (inputs.streak >= 100) BadgeId.streak100,
    if (masteredAtLeast(10)) BadgeId.mastered10,
    if (masteredAtLeast(25)) BadgeId.mastered25,
    if (masteredAtLeast(50)) BadgeId.mastered50,
    if (masteredAtLeast(100)) BadgeId.mastered100,
    if (inputs.anyBandComplete) BadgeId.bandComplete,
    if (inputs.totalCorrect >= 1000) BadgeId.correct1000,
    if (inputs.totalCorrect >= 5000) BadgeId.correct5000,
  };
}

/// XP earned per week (keyed by Monday), from answer XP plus daily goal bonuses.
Map<String, int> weeklyXp({required Iterable<({String studyDay, int xp})> answers, required Iterable<DailyPlanEntity> plans}) {
  final byWeek = <String, int>{};
  void add(String day, int xp) {
    if (xp == 0) return;
    final week = StudyDay.weekStartOf(day);
    byWeek[week] = (byWeek[week] ?? 0) + xp;
  }

  for (final answer in answers) {
    add(answer.studyDay, answer.xp);
  }
  for (final plan in plans) {
    add(plan.studyDay, plan.bonusXp);
  }
  return byWeek;
}
