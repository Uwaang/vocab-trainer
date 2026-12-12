import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/word_entity.dart';

enum WordLearningStatus { notStarted, learning, mastered }

/// A sense is mastered once its scheduled interval reaches this length.
const masteredInterval = Duration(days: 21);

bool isMastered(CardStateEntity? card) {
  final last = card?.lastReview;
  return card != null && last != null && card.due.difference(last) >= masteredInterval;
}

WordLearningStatus wordStatus(WordEntity word, Map<String, CardStateEntity> cards) {
  final senseCards = [for (final sense in word.senses) cards[sense.id]];
  if (senseCards.every((c) => c == null)) return WordLearningStatus.notStarted;
  return senseCards.every(isMastered) ? WordLearningStatus.mastered : WordLearningStatus.learning;
}
