import 'package:flutter_app/common/data/enum/speech_rate.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'learning_settings_entity.freezed.dart';
part 'learning_settings_entity.g.dart';

@freezed
abstract class LearningSettingsEntity with _$LearningSettingsEntity {
  const factory LearningSettingsEntity({
    @Default(false) bool onboarded,
    @Default(LearningSettingsEntity.defaultWordbookId) String activeWordbookId,

    /// First band to draw new senses from, per wordbook id.
    @Default(<String, int>{}) Map<String, int> startBandByWordbook,

    /// Senses added by hand even though they are below the start band.
    @Default(<String>[]) List<String> manualIncludeSenseIds,
    @Default(LearningSettingsEntity.defaultDailyNewQuota) int dailyNewQuota,
    @Default(false) bool showBlankLength,
    @Default(true) bool retypeOnWrong,
    @Default(false) bool autoPlayTts,
    @Default(SpeechRate.normal) SpeechRate speechRate,
  }) = _LearningSettingsEntity;

  const LearningSettingsEntity._();

  factory LearningSettingsEntity.fromJson(Map<String, dynamic> json) => _$LearningSettingsEntityFromJson(json);

  static const defaultWordbookId = 'nawl';
  static const defaultDailyNewQuota = 20;
  static const minDailyNewQuota = 10;
  static const maxDailyNewQuota = 100;

  int get startBand => startBandByWordbook[activeWordbookId] ?? 1;
}
