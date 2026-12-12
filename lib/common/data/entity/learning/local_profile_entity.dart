import 'package:freezed_annotation/freezed_annotation.dart';

part 'local_profile_entity.freezed.dart';
part 'local_profile_entity.g.dart';

/// The learner on this device. [accountId] links it to a server account once sign-in exists.
@freezed
abstract class LocalProfileEntity with _$LocalProfileEntity {
  const factory LocalProfileEntity({
    required String id,
    required DateTime createdAt,
    String? accountId,
    @Default(1) int schemaVersion,
  }) = _LocalProfileEntity;

  factory LocalProfileEntity.fromJson(Map<String, dynamic> json) => _$LocalProfileEntityFromJson(json);
}
