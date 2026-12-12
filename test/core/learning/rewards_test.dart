import 'package:flutter_app/common/data/entity/learning/daily_plan_entity.dart';
import 'package:flutter_app/common/data/entity/learning/gamification_entity.dart';
import 'package:flutter_app/common/data/enum/badge_id.dart';
import 'package:flutter_app/common/data/enum/league_tier.dart';
import 'package:flutter_app/common/data/enum/review_rating.dart';
import 'package:flutter_app/core/learning/rewards.dart';
import 'package:flutter_app/core/learning/study_day.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DailyPlanEntity achieved(String day) =>
      DailyPlanEntity(studyDay: day, newQuota: 20, reviewCap: 200, dueAtStart: 0, goalAchievedAt: DateTime.utc(2026));
  DailyPlanEntity missed(String day) => DailyPlanEntity(studyDay: day, newQuota: 20, reviewCap: 200, dueAtStart: 0);
  Map<String, DailyPlanEntity> days(String start, List<bool> goals) => {
    for (var i = 0; i < goals.length; i++)
      StudyDay.addDays(start, i): goals[i] ? achieved(StudyDay.addDays(start, i)) : missed(StudyDay.addDays(start, i)),
  };

  test('xp values', () {
    expect(xpFor(countsForSchedule: true, correct: true, rating: ReviewRating.good), 10);
    expect(xpFor(countsForSchedule: true, correct: true, rating: ReviewRating.hard), 5);
    expect(xpFor(countsForSchedule: false, correct: true, rating: ReviewRating.good), 3);
    expect(xpFor(countsForSchedule: true, correct: false, rating: ReviewRating.again), 0);
  });

  group('settleStreak', () {
    test('counts goal days, earns a freeze every 7 days and is idempotent', () {
      final plans = days('2026-03-01', List.filled(8, true));
      final first = settleStreak(const GamificationEntity(), plans: plans, today: '2026-03-09');
      expect(first.state.streak, 8);
      expect(first.state.freezes, 1);
      expect(first.state.lastSettledDay, '2026-03-08');
      final again = settleStreak(first.state, plans: plans, today: '2026-03-09');
      expect(again.state, first.state);
      expect(displayStreak(again.state, todayAchieved: true), 9);
    });

    test('a missed day uses a freeze, without one the streak restarts', () {
      final plans = days('2026-03-01', [...List.filled(7, true), false, true, false]);
      final result = settleStreak(const GamificationEntity(), plans: plans, today: '2026-03-11');
      expect(result.freezeDays, {'2026-03-08'});
      expect(result.state.streak, 0);
      expect(result.state.bestStreak, 8);
      expect(result.state.freezes, 0);
    });

    test('days without a plan count as missed; the first settle starts at the first plan', () {
      final result = settleStreak(const GamificationEntity(), plans: days('2026-03-01', [true]), today: '2026-03-05');
      expect(result.state.streak, 0);
      expect(result.state.lastSettledDay, '2026-03-04');
      final fresh = settleStreak(const GamificationEntity(), plans: const {}, today: '2026-03-05');
      expect(fresh.state.lastSettledDay, '2026-03-04');
    });
  });

  group('settleLeague', () {
    test('first week has no comparison, then 110 % promotes and below 90 % demotes', () {
      final xp = {'2026-03-02': 100, '2026-03-09': 110, '2026-03-16': 80};
      final state = settleLeague(const GamificationEntity(), xpByWeek: xp, today: '2026-03-25');
      expect(state.tierHistory.map((w) => (w.weekStart, w.tier, w.xp)), [
        ('2026-03-02', LeagueTier.bronze, 100),
        ('2026-03-09', LeagueTier.silver, 110),
        ('2026-03-16', LeagueTier.bronze, 80),
      ]);
      expect(state.tierHistory[2].average, 105);
      expect(state.lastSettledWeek, '2026-03-16');
      expect(settleLeague(state, xpByWeek: xp, today: '2026-03-25'), state);
      expect(leagueBaseline(state), closeTo(96.67, 0.01));
    });

    test('tiers stop at diamond and bronze', () {
      expect(LeagueTier.diamond.promoted, LeagueTier.diamond);
      expect(LeagueTier.bronze.demoted, LeagueTier.bronze);
    });

    test('weekly xp adds goal bonuses', () {
      final plan = achieved('2026-03-03').copyWith(bonusXp: 20);
      expect(weeklyXp(answers: [(studyDay: '2026-03-08', xp: 10)], plans: [plan]), {'2026-03-02': 30});
    });
  });

  test('badges follow streak, mastery, band and correct-answer thresholds', () {
    expect(
      qualifiedBadges(
        const BadgeInputs(streak: 30, totalSenses: 100, masteredSenses: 25, anyBandComplete: true, totalCorrect: 1000),
      ),
      {BadgeId.streak7, BadgeId.streak30, BadgeId.mastered10, BadgeId.mastered25, BadgeId.bandComplete, BadgeId.correct1000},
    );
    expect(
      qualifiedBadges(const BadgeInputs(streak: 0, totalSenses: 0, masteredSenses: 0, anyBandComplete: false, totalCorrect: 0)),
      isEmpty,
    );
  });
}
