import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:flutter_app/common/usecase/learning/study_snapshot.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'add_new_quota_use_case.g.dart';

/// Adds [count] new senses to today's plan (the "10 more" button).
@riverpod
Future<void> addNewQuotaUseCase(Ref ref, {int count = 10}) async {
  final snapshot = await loadStudySnapshot(LearningDeps.of(ref));
  await snapshot.store.savePlan(snapshot.plan.copyWith(newQuota: snapshot.plan.newQuota + count));
}
