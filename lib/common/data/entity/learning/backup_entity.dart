import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/learning/daily_plan_entity.dart';
import 'package:flutter_app/common/data/entity/learning/earned_badge_entity.dart';
import 'package:flutter_app/common/data/entity/learning/gamification_entity.dart';
import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/data/entity/learning/local_profile_entity.dart';
import 'package:flutter_app/common/data/entity/learning/review_log_entity.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'backup_entity.freezed.dart';
part 'backup_entity.g.dart';

/// Export file with every learning record on the device.
@freezed
abstract class BackupEntity with _$BackupEntity {
  const factory BackupEntity({
    required DateTime exportedAt,
    required LocalProfileEntity profile,
    required LearningSettingsEntity settings,
    required List<CardStateEntity> cardStates,
    required List<ReviewLogEntity> reviewLogs,
    required List<DailyPlanEntity> dailyPlans,
    required GamificationEntity gamification,
    required List<EarnedBadgeEntity> badges,
    @Default(BackupEntity.formatName) String format,
    @Default(BackupEntity.currentVersion) int version,
  }) = _BackupEntity;

  const BackupEntity._();

  factory BackupEntity.fromJson(Map<String, dynamic> json) => _$BackupEntityFromJson(json);

  static const formatName = 'vocab-trainer-backup';
  static const currentVersion = 1;
}
