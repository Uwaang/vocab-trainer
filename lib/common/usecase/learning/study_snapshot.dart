import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/learning/daily_plan_entity.dart';
import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/data/entity/learning/review_log_entity.dart';
import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:flutter_app/core/database/learning_store.dart';
import 'package:flutter_app/core/learning/study_day.dart';
import 'package:flutter_app/core/learning/study_plan.dart';
import 'package:flutter_app/core/learning/wordbook_index.dart';

/// Everything needed to decide what to study now.
class StudySnapshot {
  const StudySnapshot({
    required this.store,
    required this.index,
    required this.settings,
    required this.cards,
    required this.plan,
    required this.todayLogs,
    required this.progress,
    required this.availability,
    required this.now,
  });

  final LearningStore store;
  final WordbookIndex index;
  final LearningSettingsEntity settings;
  final Map<String, CardStateEntity> cards;
  final DailyPlanEntity plan;
  final List<ReviewLogEntity> todayLogs;
  final TodayProgress progress;
  final Availability availability;
  final DateTime now;

  String get today => plan.studyDay;
}

/// Reads the current learning state, creating today's plan when the day is first opened.
///
/// A plain function rather than a provider so every call reads fresh data.
Future<StudySnapshot> loadStudySnapshot(LearningDeps deps) async {
  final store = await deps.store;
  final index = await deps.wordbook;
  final now = deps.clock();
  final today = StudyDay.of(now);
  final settings = await store.settings();
  final cards = await store.cards();
  var plan = await store.plan(today);
  if (plan == null) {
    plan = planDay(studyDay: today, dailyNewQuota: settings.dailyNewQuota, dueCount: countDue(cards.values, index, now));
    await store.savePlan(plan);
  }
  final todayLogs = await store.logsOfDay(today);
  final progress = TodayProgress.fromLogs(todayLogs, index);
  final availability = availableToday(
    index: index,
    cards: cards,
    plan: plan,
    progress: progress,
    startBand: settings.startBand,
    manualIncludeSenseIds: settings.manualIncludeSenseIds.toSet(),
    now: now,
    scheduler: deps.scheduler,
  );
  return StudySnapshot(
    store: store,
    index: index,
    settings: settings,
    cards: cards,
    plan: plan,
    todayLogs: todayLogs,
    progress: progress,
    availability: availability,
    now: now,
  );
}
