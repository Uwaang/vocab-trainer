// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'example_entity.freezed.dart';
part 'example_entity.g.dart';

@freezed
abstract class ExampleEntity with _$ExampleEntity {
  const factory ExampleEntity({
    /// Stable id `<sense id>:<sentence hash>`.
    required String id,
    required String en,

    /// The exact form of the word in [en]; it becomes the blank.
    required String answer,
    @JsonKey(name: 'answer_start') required int answerStart,
    required String ko,
    @JsonKey(name: 'ko_hl_start') required int koHlStart,
    @JsonKey(name: 'ko_hl_len') required int koHlLen,
  }) = _ExampleEntity;

  factory ExampleEntity.fromJson(Map<String, dynamic> json) => _$ExampleEntityFromJson(json);
}
