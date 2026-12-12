import 'dart:math';

import 'package:flutter_app/common/provider/learning_engine_provider.dart';
import 'package:flutter_app/common/usecase/wordbook/load_wordbook_use_case.dart';
import 'package:flutter_app/core/database/app_database.dart';
import 'package:flutter_app/core/database/learning_store.dart';
import 'package:flutter_app/core/learning/srs_scheduler.dart';
import 'package:flutter_app/core/learning/wordbook_index.dart';
import 'package:flutter_app/core/tts/tts_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sembast/sembast_memory.dart';

var _databaseCount = 0;

/// A fresh in-memory learning database.
Future<LearningStore> memoryLearningStore() async =>
    LearningStore(await newDatabaseFactoryMemory().openDatabase('learning_${_databaseCount++}.db'));

/// Provider overrides for learning tests: in-memory store, fixed wordbook, controllable clock, silent speech.
class LearningTestHarness {
  LearningTestHarness({required this.wordbook, required this.store, required this.now});

  final WordbookIndex wordbook;
  final LearningStore store;
  DateTime now;

  ProviderContainer container() => ProviderContainer(
    overrides: [
      learningStoreProvider.overrideWith((ref) async => store),
      wordbookProvider.overrideWith((ref) async => wordbook),
      clockProvider.overrideWithValue(() => now),
      randomProvider.overrideWithValue(Random(0)),
      srsSchedulerProvider.overrideWithValue(SrsScheduler(enableFuzzing: false)),
      ttsServiceProvider.overrideWith((ref) async => const NoopTtsService()),
    ],
  );
}
