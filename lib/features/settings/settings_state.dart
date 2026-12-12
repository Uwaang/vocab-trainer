import 'package:flutter/material.dart';
import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/provider/learning_settings_provider.dart';
import 'package:flutter_app/common/provider/theme_mode_provider.dart';
import 'package:flutter_app/common/usecase/wordbook/load_wordbook_use_case.dart';
import 'package:flutter_app/core/tts/tts_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_state.g.dart';

class SettingsState {
  const SettingsState({
    required this.settings,
    required this.themeMode,
    required this.bands,
    required this.ttsAvailable,
  });

  final LearningSettingsEntity settings;
  final ThemeMode themeMode;
  final List<int> bands;
  final bool ttsAvailable;
}

@riverpod
Future<SettingsState> settingsState(Ref ref) async {
  final settings = ref.watch(learningSettingsProvider.future);
  final themeMode = ref.watch(themeModeProvider.future);
  final wordbook = ref.watch(wordbookProvider.future);
  final tts = ref.watch(ttsServiceProvider.future);
  return SettingsState(
    settings: await settings,
    themeMode: await themeMode,
    bands: (await wordbook).bands,
    ttsAvailable: (await tts).isAvailable,
  );
}
