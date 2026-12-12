import 'package:flutter_app/common/data/entity/learning/local_profile_entity.dart';
import 'package:flutter_app/common/provider/learning_settings_provider.dart';
import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'complete_onboarding_use_case.g.dart';

/// Creates the local profile and stores the chosen start band.
@riverpod
Future<void> completeOnboardingUseCase(Ref ref, {required int startBand}) async {
  final deps = LearningDeps.of(ref);
  final settingsNotifier = ref.read(learningSettingsProvider.notifier);
  final settingsFuture = ref.read(learningSettingsProvider.future);
  final store = await deps.store;
  final now = deps.clock().toUtc();
  await store.ensureProfile(() => LocalProfileEntity(id: deps.newId(), createdAt: now));
  final settings = await settingsFuture;
  await settingsNotifier.save(
    settings.copyWith(
      onboarded: true,
      startBandByWordbook: {...settings.startBandByWordbook, settings.activeWordbookId: startBand},
    ),
  );
}
