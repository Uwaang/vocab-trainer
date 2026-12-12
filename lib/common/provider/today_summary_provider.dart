import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:flutter_app/common/usecase/learning/study_snapshot.dart';
import 'package:flutter_app/core/learning/study_plan.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'today_summary_provider.g.dart';

enum NewQuotaReduction { none, halved, stopped }

/// Progress toward today's goal for the home screen.
class TodaySummary {
  const TodaySummary({
    required this.reviewDone,
    required this.reviewTotal,
    required this.newDone,
    required this.newTotal,
    required this.goalAchieved,
    required this.todayXp,
    required this.reduction,
  });

  final int reviewDone;
  final int reviewTotal;
  final int newDone;
  final int newTotal;
  final bool goalAchieved;
  final int todayXp;
  final NewQuotaReduction reduction;

  int get remaining => reviewTotal - reviewDone + newTotal - newDone;
  bool get hasWork => remaining > 0;
}

@riverpod
Future<TodaySummary> todaySummary(Ref ref) async {
  final snapshot = await loadStudySnapshot(LearningDeps.of(ref));
  final progress = snapshot.progress;
  final dueAtStart = snapshot.plan.dueAtStart;
  return TodaySummary(
    reviewDone: progress.reviewsDone,
    reviewTotal: progress.reviewsDone + snapshot.availability.reviews.length,
    newDone: progress.newStarted,
    newTotal: progress.newStarted + snapshot.availability.fresh.length,
    goalAchieved: snapshot.plan.goalAchievedAt != null,
    todayXp: snapshot.todayLogs.fold(0, (sum, log) => sum + log.xp) + snapshot.plan.bonusXp,
    reduction: dueAtStart >= PlanRules.stopNewAt
        ? NewQuotaReduction.stopped
        : dueAtStart > PlanRules.halveNewAbove
        ? NewQuotaReduction.halved
        : NewQuotaReduction.none,
  );
}
