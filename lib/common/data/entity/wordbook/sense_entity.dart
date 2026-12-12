import 'package:flutter_app/common/data/entity/wordbook/example_entity.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'sense_entity.freezed.dart';
part 'sense_entity.g.dart';

/// One meaning of a word; the unit that is scheduled and learned.
@freezed
abstract class SenseEntity with _$SenseEntity {
  const factory SenseEntity({
    /// Stable id `<lemma>:<key>`; learning records are keyed by it.
    required String id,
    required String key,
    required String lemma,
    required String ko,
    required String gloss,
    required List<ExampleEntity> examples,
  }) = _SenseEntity;

  factory SenseEntity.fromJson(Map<String, dynamic> json) => _$SenseEntityFromJson(json);
}
