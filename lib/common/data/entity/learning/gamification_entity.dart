import 'package:flutter_app/common/data/enum/league_tier.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'gamification_entity.freezed.dart';
part 'gamification_entity.g.dart';

/// Settled streak and league state.
@freezed
abstract class GamificationEntity with _$GamificationEntity {
  const factory GamificationEntity({
    /// Consecutive goal days up to and including [lastSettledDay].
    @Default(0) int streak,
    @Default(0) int bestStreak,
    @Default(0) int freezes,
    String? lastSettledDay,
    @Default(LeagueTier.bronze) LeagueTier tier,
    @Default(<LeagueWeekEntity>[]) List<LeagueWeekEntity> tierHistory,

    /// Monday of the last week whose league result was settled.
    String? lastSettledWeek,
  }) = _GamificationEntity;

  factory GamificationEntity.fromJson(Map<String, dynamic> json) => _$GamificationEntityFromJson(json);
}

/// The result of one settled league week.
@freezed
abstract class LeagueWeekEntity with _$LeagueWeekEntity {
  const factory LeagueWeekEntity({
    required String weekStart,
    required LeagueTier tier,
    required int xp,

    /// Average XP of up to four previous weeks; null for the first week.
    double? average,
  }) = _LeagueWeekEntity;

  factory LeagueWeekEntity.fromJson(Map<String, dynamic> json) => _$LeagueWeekEntityFromJson(json);
}
