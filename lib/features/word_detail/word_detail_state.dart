import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/example_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/sense_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/word_entity.dart';
import 'package:flutter_app/common/provider/card_states_provider.dart';
import 'package:flutter_app/common/provider/learning_engine_provider.dart';
import 'package:flutter_app/common/provider/learning_settings_provider.dart';
import 'package:flutter_app/common/usecase/wordbook/load_wordbook_use_case.dart';
import 'package:flutter_app/core/learning/word_status.dart';
import 'package:flutter_app/core/tts/tts_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'word_detail_state.g.dart';

class SenseDetail {
  const SenseDetail({required this.sense, required this.card, required this.preview, required this.retention});

  final SenseEntity sense;
  final CardStateEntity? card;

  /// The example seen most recently, or the first one before studying.
  final ExampleEntity? preview;

  /// Recall probability now, 0..1; null before studying.
  final double? retention;

  bool get mastered => isMastered(card);
}

class WordDetailState {
  const WordDetailState({required this.word, required this.senses, required this.settings, required this.ttsAvailable});

  /// Null when the wordbook has no such word.
  final WordEntity? word;
  final List<SenseDetail> senses;
  final LearningSettingsEntity settings;
  final bool ttsAvailable;
}

@riverpod
Future<WordDetailState> wordDetailState(Ref ref, String lemma) async {
  final index = ref.watch(wordbookProvider.future);
  final cards = ref.watch(cardStatesProvider.future);
  final settings = ref.watch(learningSettingsProvider.future);
  final tts = ref.watch(ttsServiceProvider.future);
  final now = ref.read(clockProvider)();
  final scheduler = ref.read(srsSchedulerProvider);

  final word = (await index).wordByLemma[lemma];
  final cardMap = await cards;
  final senses = [
    for (final sense in word?.senses ?? const <SenseEntity>[])
      () {
        final card = cardMap[sense.id];
        final lastId = card?.lastExampleId;
        final preview = sense.examples.where((e) => e.id == lastId).firstOrNull ?? sense.examples.firstOrNull;
        return SenseDetail(
          sense: sense,
          card: card,
          preview: preview,
          retention: card == null ? null : scheduler.retrievability(card, now),
        );
      }(),
  ];
  return WordDetailState(word: word, senses: senses, settings: await settings, ttsAvailable: (await tts).isAvailable);
}
