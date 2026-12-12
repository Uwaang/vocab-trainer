import 'package:freezed_annotation/freezed_annotation.dart';

part 'daily_plan_entity.freezed.dart';
part 'daily_plan_entity.g.dart';

/// The quota fixed for one study day when it is first opened.
@freezed
abstract class DailyPlanEntity with _$DailyPlanEntity {
  const factory DailyPlanEntity({
    required String studyDay,
    required int newQuota,
    required int reviewCap,
    required int dueAtStart,
    DateTime? goalAchievedAt,
    @Default(0) int bonusXp,
    @Default(false) bool freezeUsed,
  }) = _DailyPlanEntity;

  factory DailyPlanEntity.fromJson(Map<String, dynamic> json) => _$DailyPlanEntityFromJson(json);
}
