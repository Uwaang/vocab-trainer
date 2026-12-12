import 'package:flutter_app/common/data/enum/badge_id.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'earned_badge_entity.freezed.dart';
part 'earned_badge_entity.g.dart';

@freezed
abstract class EarnedBadgeEntity with _$EarnedBadgeEntity {
  const factory EarnedBadgeEntity({
    required BadgeId id,
    required DateTime earnedAt,
  }) = _EarnedBadgeEntity;

  factory EarnedBadgeEntity.fromJson(Map<String, dynamic> json) => _$EarnedBadgeEntityFromJson(json);
}
