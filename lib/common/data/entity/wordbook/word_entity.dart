import 'package:flutter_app/common/data/entity/wordbook/sense_entity.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'word_entity.freezed.dart';
part 'word_entity.g.dart';

@freezed
abstract class WordEntity with _$WordEntity {
  const factory WordEntity({
    required String lemma,
    required String pos,
    required int rank,
    required int band,
    required List<String> forms,
    required List<SenseEntity> senses,
  }) = _WordEntity;

  factory WordEntity.fromJson(Map<String, dynamic> json) => _$WordEntityFromJson(json);
}
