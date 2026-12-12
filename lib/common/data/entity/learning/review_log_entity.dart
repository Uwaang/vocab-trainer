import 'package:flutter_app/common/data/enum/question_kind.dart';
import 'package:flutter_app/common/data/enum/review_rating.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'review_log_entity.freezed.dart';
part 'review_log_entity.g.dart';

/// One answered question. Logs are append-only.
@freezed
abstract class ReviewLogEntity with _$ReviewLogEntity {
  const factory ReviewLogEntity({
    required String id,
    required String profileId,
    required String senseId,
    required QuestionKind kind,
    required bool correct,
    required bool countsForSchedule,
    required DateTime reviewedAt,

    /// Study day (`yyyy-MM-dd`, 04:00 boundary) in local time when answered.
    required String studyDay,
    String? exampleId,

    /// Null for end-of-session retries, which do not affect scheduling.
    ReviewRating? rating,
    @Default(0) int hintsUsed,
    @Default(false) bool nearMiss,
    @Default(false) bool wasNew,
    @Default(0) int responseMs,
    @Default(0) int xp,
  }) = _ReviewLogEntity;

  factory ReviewLogEntity.fromJson(Map<String, dynamic> json) => _$ReviewLogEntityFromJson(json);
}
