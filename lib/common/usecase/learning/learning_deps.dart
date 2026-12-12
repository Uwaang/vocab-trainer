import 'dart:math';

import 'package:flutter_app/common/provider/learning_engine_provider.dart';
import 'package:flutter_app/common/usecase/wordbook/load_wordbook_use_case.dart';
import 'package:flutter_app/core/database/app_database.dart';
import 'package:flutter_app/core/database/learning_store.dart';
import 'package:flutter_app/core/learning/srs_scheduler.dart';
import 'package:flutter_app/core/learning/wordbook_index.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Dependencies of the learning use cases, read synchronously before the first `await`.
///
/// Use-case providers are auto-disposed and their [Ref] can no longer be used once they
/// suspend, so every dependency is captured up front.
class LearningDeps {
  LearningDeps.of(Ref ref)
    : store = ref.read(learningStoreProvider.future),
      wordbook = ref.read(wordbookProvider.future),
      clock = ref.read(clockProvider),
      scheduler = ref.read(srsSchedulerProvider),
      random = ref.read(randomProvider),
      newId = ref.read(idGeneratorProvider);

  final Future<LearningStore> store;
  final Future<WordbookIndex> wordbook;
  final DateTime Function() clock;
  final SrsScheduler scheduler;
  final Random random;
  final String Function() newId;
}
