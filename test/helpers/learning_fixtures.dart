import 'dart:io';

import 'package:flutter_app/common/data/entity/wordbook/example_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/sense_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/word_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/wordbook_entity.dart';
import 'package:flutter_app/common/usecase/wordbook/load_wordbook_use_case.dart';
import 'package:flutter_app/core/learning/wordbook_index.dart';

/// The bundled pilot wordbook asset.
WordbookIndex loadBundledWordbook() => WordbookIndex(parseWordbook(File('assets/data/wordbooks/nawl.json').readAsStringSync()));

ExampleEntity testExample(String senseId, int n, {String answer = 'word'}) => ExampleEntity(
  id: '$senseId:$n',
  en: 'This $answer is example $n.',
  answer: answer,
  answerStart: 5,
  ko: '이것은 예문 $n 이다.',
  koHlStart: 0,
  koHlLen: 2,
);

/// A small wordbook: words `w1`..`wN`, rank = number, band = (number - 1) ~/ 2 + 1, [senses] senses each.
WordbookIndex testWordbook({int words = 6, int senses = 1, int examples = 3}) {
  final list = [
    for (var w = 1; w <= words; w++)
      WordEntity(
        lemma: 'w$w',
        pos: 'noun',
        rank: w,
        band: (w - 1) ~/ 2 + 1,
        forms: ['w$w'],
        senses: [
          for (var s = 1; s <= senses; s++)
            SenseEntity(
              id: 'w$w:s$s',
              key: 's$s',
              lemma: 'w$w',
              ko: '뜻 $w-$s',
              gloss: 'meaning $w-$s',
              examples: [for (var e = 1; e <= examples; e++) testExample('w$w:s$s', e, answer: 'w$w')],
            ),
        ],
      ),
  ];
  return WordbookIndex(
    WordbookEntity(id: 'test', title: 'Test', source: 'test', attribution: 'test', license: 'CC BY-SA 4.0', words: list),
  );
}
