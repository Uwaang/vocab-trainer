import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:flutter_app/common/usecase/learning/study_snapshot.dart';
import 'package:flutter_app/core/learning/study_plan.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'build_session_use_case.g.dart';

/// The next batch of questions for today; empty when nothing is left.
@riverpod
Future<List<QueueItem>> buildSessionUseCase(Ref ref) => buildStudyQueue(LearningDeps.of(ref));

/// Builds the next batch with already captured [deps], for callers that outlive one `await`.
Future<List<QueueItem>> buildStudyQueue(LearningDeps deps) async {
  final snapshot = await loadStudySnapshot(deps);
  return buildSession(snapshot.availability, random: deps.random);
}
