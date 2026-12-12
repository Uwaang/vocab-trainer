import 'package:flutter_app/common/data/entity/learning/earned_badge_entity.dart';
import 'package:flutter_app/common/data/entity/learning/gamification_entity.dart';
import 'package:flutter_app/common/provider/gamification_provider.dart';
import 'package:flutter_app/common/provider/learning_engine_provider.dart';
import 'package:flutter_app/core/database/app_database.dart';
import 'package:flutter_app/core/learning/study_day.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'stats_state.g.dart';

class DayCount {
  const DayCount({required this.studyDay, required this.answers});

  final String studyDay;
  final int answers;
}

class StatsState {
  const StatsState({
    required this.days,
    required this.totalAnswers,
    required this.correctAnswers,
    required this.streak,
    required this.bestStreak,
    required this.leagueHistory,
    required this.badges,
  });

  /// Oldest first, today last.
  final List<DayCount> days;
  final int totalAnswers;
  final int correctAnswers;
  final int streak;
  final int bestStreak;

  /// Most recent week first.
  final List<LeagueWeekEntity> leagueHistory;
  final List<EarnedBadgeEntity> badges;

  /// Share of first answers that were right, 0..100; null before any answer.
  int? get accuracyPercent => totalAnswers == 0 ? null : (correctAnswers * 100 / totalAnswers).round();
}

const statsDays = 14;

@riverpod
Future<StatsState> statsState(Ref ref) async {
  final storeFuture = ref.watch(learningStoreProvider.future);
  final gamificationFuture = ref.watch(gamificationSummaryProvider.future);
  final today = StudyDay.of(ref.read(clockProvider)());

  final store = await storeFuture;
  final gamification = await gamificationFuture;
  final logs = (await store.logs()).where((log) => log.countsForSchedule).toList();

  final firstDay = StudyDay.addDays(today, 1 - statsDays);
  final perDay = <String, int>{};
  for (final log in logs) {
    if (log.studyDay.compareTo(firstDay) >= 0) perDay.update(log.studyDay, (n) => n + 1, ifAbsent: () => 1);
  }
  return StatsState(
    days: [
      for (var i = 0; i < statsDays; i++)
        DayCount(studyDay: StudyDay.addDays(firstDay, i), answers: perDay[StudyDay.addDays(firstDay, i)] ?? 0),
    ],
    totalAnswers: logs.length,
    correctAnswers: logs.where((log) => log.correct).length,
    streak: gamification.streak,
    bestStreak: gamification.state.bestStreak,
    leagueHistory: gamification.state.tierHistory.reversed.toList(),
    badges: gamification.badges,
  );
}
