import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_app/common/data/entity/learning/backup_entity.dart';
import 'package:flutter_app/common/data/entity/learning/local_profile_entity.dart';
import 'package:flutter_app/common/provider/learning_settings_provider.dart';
import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'backup_use_case.g.dart';

/// Thrown when an imported file is not a supported backup.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

/// Every learning record as UTF-8 JSON.
@riverpod
Future<Uint8List> exportBackupUseCase(Ref ref) async {
  final deps = LearningDeps.of(ref);
  final store = await deps.store;
  final now = deps.clock().toUtc();
  final profile = await store.ensureProfile(() => LocalProfileEntity(id: deps.newId(), createdAt: now));
  final backup = await store.export(now: now, profile: profile);
  return Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent(' ').convert(backup.toJson())));
}

/// Replaces all learning records with the backup in [bytes].
@riverpod
Future<void> importBackupUseCase(Ref ref, {required Uint8List bytes}) async {
  final backup = parseBackup(bytes);
  final settingsNotifier = ref.read(learningSettingsProvider.notifier);
  final store = await LearningDeps.of(ref).store;
  await store.import(backup);
  settingsNotifier.reload();
}

/// Deletes learning progress; settings and profile stay.
@riverpod
Future<void> resetLearningUseCase(Ref ref) async {
  final store = await LearningDeps.of(ref).store;
  await store.resetLearning();
}

BackupEntity parseBackup(Uint8List bytes) {
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(bytes));
  } on FormatException catch (e) {
    throw BackupFormatException('not JSON: ${e.message}');
  }
  if (json is! Map<String, dynamic> || json['format'] != BackupEntity.formatName) {
    throw const BackupFormatException('not a vocab-trainer backup');
  }
  final version = json['version'];
  if (version is! int || version > BackupEntity.currentVersion) {
    throw BackupFormatException('unsupported version $version');
  }
  try {
    return BackupEntity.fromJson(json);
  } on Object catch (e) {
    throw BackupFormatException('invalid content: $e');
  }
}
