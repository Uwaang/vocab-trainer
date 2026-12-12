import 'package:flutter_app/common/data/entity/wordbook/word_entity.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'wordbook_entity.freezed.dart';
part 'wordbook_entity.g.dart';

/// A bundled wordbook asset as built by `tool/wordbook.py`.
@freezed
abstract class WordbookEntity with _$WordbookEntity {
  const factory WordbookEntity({
    required String id,
    required String title,
    required String source,
    required String attribution,
    required String license,
    required List<WordEntity> words,
  }) = _WordbookEntity;

  factory WordbookEntity.fromJson(Map<String, dynamic> json) => _$WordbookEntityFromJson(json);
}
