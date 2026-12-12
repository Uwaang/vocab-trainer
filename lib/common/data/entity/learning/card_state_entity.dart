import 'package:freezed_annotation/freezed_annotation.dart';

part 'card_state_entity.freezed.dart';
part 'card_state_entity.g.dart';

/// Scheduling state of one sense. All times are UTC.
///
/// It can be rebuilt from the review logs; [updatedAt] decides which copy is newer when merging.
@freezed
abstract class CardStateEntity with _$CardStateEntity {
  const factory CardStateEntity({
    required String senseId,

    /// FSRS state value: 1 learning, 2 review, 3 relearning.
    required int fsrsState,
    required DateTime due,
    required DateTime updatedAt,
    int? step,
    double? stability,
    double? difficulty,
    DateTime? lastReview,
    @Default(0) int reps,
    @Default(0) int lapses,

    /// Correct scheduled answers since the last lapse.
    @Default(0) int successfulReviews,

    /// When each example was last shown, by example id.
    @Default(<String, DateTime>{}) Map<String, DateTime> exampleSeenAt,
    String? lastExampleId,
  }) = _CardStateEntity;

  factory CardStateEntity.fromJson(Map<String, dynamic> json) => _$CardStateEntityFromJson(json);
}
