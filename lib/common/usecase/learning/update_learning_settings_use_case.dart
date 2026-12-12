import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/provider/learning_settings_provider.dart';
import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:flutter_app/core/learning/study_day.dart';
import 'package:flutter_app/core/learning/study_plan.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'update_learning_settings_use_case.g.dart';

/// Saves [settings]; a new daily quota also applies to today's plan, not only from tomorrow.
@riverpod
Future<void> updateLearningSettingsUseCase(Ref ref, {required LearningSettingsEntity settings}) async {
  final deps = LearningDeps.of(ref);
  final notifier = ref.read(learningSettingsProvider.notifier);
  final previous = await ref.read(learningSettingsProvider.future);
  await notifier.save(settings);
  if (previous.dailyNewQuota == settings.dailyNewQuota) return;

  final store = await deps.store;
  final today = StudyDay.of(deps.clock());
  final plan = await store.plan(today);
  if (plan == null) return;
  final replanned = planDay(studyDay: today, dailyNewQuota: settings.dailyNewQuota, dueCount: plan.dueAtStart);
  await store.savePlan(plan.copyWith(newQuota: replanned.newQuota));
}
