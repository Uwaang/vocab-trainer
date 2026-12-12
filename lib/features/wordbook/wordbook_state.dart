import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/word_entity.dart';
import 'package:flutter_app/common/provider/card_states_provider.dart';
import 'package:flutter_app/common/usecase/wordbook/load_wordbook_use_case.dart';
import 'package:flutter_app/core/learning/answer_grader.dart';
import 'package:flutter_app/core/learning/word_status.dart';
import 'package:flutter_app/core/learning/wordbook_index.dart';
import 'package:flutter_app/core/riverpod/state_handler.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'wordbook_state.freezed.dart';
part 'wordbook_state.g.dart';

class WordStatusItem {
  const WordStatusItem({required this.word, required this.status});

  final WordEntity word;
  final WordLearningStatus status;
}

@freezed
abstract class WordbookState with _$WordbookState {
  const factory WordbookState({
    required WordbookIndex index,
    required Map<String, CardStateEntity> cards,
    @Default('') String query,
    int? bandFilter,
  }) = _WordbookState;

  const WordbookState._();

  List<WordStatusItem> get items {
    final needle = AnswerGrader.normalize(query);
    return [
      for (final word in index.words)
        if ((bandFilter == null || word.band == bandFilter) && (needle.isEmpty || _matches(word, needle)))
          WordStatusItem(word: word, status: wordStatus(word, cards)),
    ];
  }

  ({int mastered, int learning, int total}) get progress {
    var mastered = 0;
    var learning = 0;
    for (final word in index.words) {
      switch (wordStatus(word, cards)) {
        case WordLearningStatus.mastered:
          mastered++;
        case WordLearningStatus.learning:
          learning++;
        case WordLearningStatus.notStarted:
          break;
      }
    }
    return (mastered: mastered, learning: learning, total: index.words.length);
  }

  static bool _matches(WordEntity word, String needle) =>
      word.lemma.contains(needle) ||
      word.forms.any((form) => form.toLowerCase().contains(needle)) ||
      word.senses.any((sense) => sense.ko.contains(needle) || sense.gloss.toLowerCase().contains(needle));
}

@riverpod
class WordbookStateNotifier extends _$WordbookStateNotifier with AutoDisposeStateHandler<WordbookState> {
  @override
  FutureOr<WordbookState> build() async {
    final index = ref.watch(wordbookProvider.future);
    final cards = ref.watch(cardStatesProvider.future);
    final previous = state.value;
    return WordbookState(
      index: await index,
      cards: await cards,
      query: previous?.query ?? '',
      bandFilter: previous?.bandFilter,
    );
  }

  void setQuery(String query) => setStateData(currentData?.copyWith(query: query));

  void setBandFilter(int? band) => setStateData(currentData?.copyWith(bandFilter: band));
}
