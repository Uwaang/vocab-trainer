import 'package:flutter_app/common/data/entity/wordbook/example_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/sense_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/word_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/wordbook_entity.dart';

/// A loaded wordbook with lookup tables, built once per app run.
class WordbookIndex {
  WordbookIndex(this.wordbook)
    : words = [...wordbook.words]..sort((a, b) => a.rank.compareTo(b.rank)),
      wordByLemma = {for (final w in wordbook.words) w.lemma: w},
      senseById = {
        for (final w in wordbook.words)
          for (final s in w.senses) s.id: s,
      },
      exampleById = {
        for (final w in wordbook.words)
          for (final s in w.senses)
            for (final e in s.examples) e.id: e,
      };

  final WordbookEntity wordbook;

  /// Words in rank order (most frequent first).
  final List<WordEntity> words;
  final Map<String, WordEntity> wordByLemma;
  final Map<String, SenseEntity> senseById;
  final Map<String, ExampleEntity> exampleById;

  WordEntity? wordOfSense(String senseId) {
    final sense = senseById[senseId];
    return sense == null ? null : wordByLemma[sense.lemma];
  }

  int get senseCount => senseById.length;

  List<int> get bands => {for (final w in words) w.band}.toList()..sort();
}
