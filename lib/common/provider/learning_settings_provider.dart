import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/core/database/app_database.dart';
import 'package:flutter_app/core/riverpod/state_handler.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'learning_settings_provider.g.dart';

@Riverpod(keepAlive: true)
class LearningSettingsNotifier extends _$LearningSettingsNotifier with StateHandler {
  @override
  FutureOr<LearningSettingsEntity> build() async {
    final store = await ref.watch(learningStoreProvider.future);
    return store.settings();
  }

  Future<void> save(LearningSettingsEntity settings) async {
    final store = await ref.read(learningStoreProvider.future);
    await store.saveSettings(settings);
    setStateData(settings);
  }

  /// Re-reads the settings, for example after a backup import.
  void reload() => ref.invalidateSelf();
}
