import 'dart:math';

import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/learning/review_log_entity.dart';
import 'package:flutter_app/common/data/enum/question_kind.dart';
import 'package:flutter_app/core/learning/example_picker.dart';
import 'package:flutter_app/core/learning/srs_scheduler.dart';
import 'package:flutter_app/core/learning/study_plan.dart';
import 'package:flutter_app/core/learning/word_status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/learning_fixtures.dart';

void main() {
  final now = DateTime(2026, 3, 10, 12);
  final scheduler = SrsScheduler(enableFuzzing: false);

  CardStateEntity card(String senseId, {int dueInDays = 0, int successes = 1, double stability = 5}) => CardStateEntity(
    senseId: senseId,
    fsrsState: 2,
    due: now.add(Duration(days: dueInDays)).toUtc(),
    updatedAt: now.toUtc(),
    stability: stability,
    difficulty: 5,
    lastReview: now.subtract(const Duration(days: 3)).toUtc(),
    successfulReviews: successes,
  );

  Availability available(
    Map<String, CardStateEntity> cards, {
    int newQuota = 20,
    TodayProgress progress = const TodayProgress(),
    int startBand = 1,
    int words = 6,
    int senses = 1,
  }) => availableToday(
    index: testWordbook(words: words, senses: senses),
    cards: cards,
    plan: planDay(studyDay: '2026-03-10', dailyNewQuota: newQuota, dueCount: 0),
    progress: progress,
    startBand: startBand,
    manualIncludeSenseIds: const {},
    now: now,
    scheduler: scheduler,
  );

  group('planDay', () {
    test('halves new senses above 100 due and stops them at 200', () {
      expect(planDay(studyDay: 'd', dailyNewQuota: 20, dueCount: 100).newQuota, 20);
      expect(planDay(studyDay: 'd', dailyNewQuota: 20, dueCount: 101).newQuota, 10);
      expect(planDay(studyDay: 'd', dailyNewQuota: 20, dueCount: 200).newQuota, 0);
      expect(planDay(studyDay: 'd', dailyNewQuota: 20, dueCount: 0).reviewCap, 200);
    });
  });

  group('availableToday', () {
    test('new senses come in rank order from the start band, limited by the quota', () {
      final result = available({}, newQuota: 3, startBand: 2);
      expect(result.reviews, isEmpty);
      expect(result.fresh.map((c) => c.sense.id), ['w3:s1', 'w4:s1', 'w5:s1']);
    });

    test('due reviews come first by lowest recall and future ones are left out', () {
      final cards = {
        'w1:s1': card('w1:s1', stability: 20),
        'w2:s1': card('w2:s1', stability: 1),
        'w3:s1': card('w3:s1', dueInDays: 3),
      };
      final result = available(cards, newQuota: 0);
      expect(result.reviews.map((c) => c.sense.id), ['w2:s1', 'w1:s1']);
    });

    test('only one sense per word per day, and none of a word studied today', () {
      final cards = {'w1:s1': card('w1:s1'), 'w1:s2': card('w1:s2')};
      final result = available(cards, senses: 2, words: 3);
      expect(result.reviews.map((c) => c.sense.id), ['w1:s1']);
      expect(result.fresh.map((c) => c.sense.id), ['w2:s1', 'w3:s1']);

      final studied = available(cards, senses: 2, words: 3, progress: const TodayProgress(studiedLemmas: {'w1', 'w2'}));
      expect(studied.reviews, isEmpty);
      expect(studied.fresh.map((c) => c.sense.id), ['w3:s1']);
    });

    test('progress uses up the quota and the review cap', () {
      final result = available({}, newQuota: 3, progress: const TodayProgress(newStarted: 2));
      expect(result.fresh, hasLength(1));
    });

    test('TodayProgress counts scheduled answers only', () {
      final index = testWordbook();
      ReviewLogEntity log(String sense, {bool wasNew = false, bool counts = true}) => ReviewLogEntity(
        id: sense,
        profileId: 'p',
        senseId: sense,
        kind: QuestionKind.example,
        correct: true,
        countsForSchedule: counts,
        wasNew: wasNew,
        reviewedAt: now.toUtc(),
        studyDay: '2026-03-10',
      );
      final progress = TodayProgress.fromLogs([log('w1:s1', wasNew: true), log('w2:s1'), log('w3:s1', counts: false)], index);
      expect((progress.newStarted, progress.reviewsDone), (1, 1));
      expect(progress.studiedLemmas, {'w1', 'w2'});
    });
  });

  group('buildSession', () {
    test('spreads new senses among reviews and caps the size', () {
      final cards = {for (var i = 1; i <= 4; i++) 'w$i:s1': card('w$i:s1', stability: i.toDouble())};
      final result = available(cards, newQuota: 2);
      final session = buildSession(result, random: Random(1), size: 5);
      expect(session, hasLength(5));
      expect(session.where((q) => q.isNew), hasLength(2));
      expect(session.first.isNew, isFalse);
      for (var i = 1; i < session.length; i++) {
        expect(session[i].isNew && session[i - 1].isNew, isFalse);
      }
    });

    test('new senses always get an example; well-known ones sometimes a meaning question', () {
      final cards = {for (var i = 1; i <= 6; i++) 'w$i:s1': card('w$i:s1', successes: 5)};
      final kinds = <QuestionKind>{};
      for (var seed = 0; seed < 20; seed++) {
        kinds.addAll(buildSession(available(cards, newQuota: 0), random: Random(seed)).map((q) => q.kind));
      }
      expect(kinds, {QuestionKind.example, QuestionKind.meaning});
      final fresh = buildSession(available({}), random: Random(0));
      expect(fresh.every((q) => q.kind == QuestionKind.example && q.example != null), isTrue);
    });
  });

  group('pickExample', () {
    final sense = testWordbook().senseById['w1:s1']!;
    test('prefers unseen, then least recently seen, never the last one', () {
      final t = DateTime.utc(2026);
      expect(pickExample(sense, seenAt: {'w1:s1:1': t}).id, 'w1:s1:2');
      final allSeen = {'w1:s1:1': t.add(const Duration(days: 2)), 'w1:s1:2': t, 'w1:s1:3': t.add(const Duration(days: 1))};
      expect(pickExample(sense, seenAt: allSeen).id, 'w1:s1:2');
      expect(pickExample(sense, seenAt: allSeen, lastExampleId: 'w1:s1:2').id, 'w1:s1:3');
    });
  });

  group('wordStatus', () {
    test('mastered needs every sense scheduled 21 days or more ahead', () {
      final word = testWordbook(senses: 2).wordByLemma['w1']!;
      expect(wordStatus(word, {}), WordLearningStatus.notStarted);
      final long = card('w1:s1', dueInDays: 25);
      expect(wordStatus(word, {'w1:s1': long}), WordLearningStatus.learning);
      expect(wordStatus(word, {'w1:s1': long, 'w1:s2': card('w1:s2', dueInDays: 30)}), WordLearningStatus.mastered);
    });
  });
}
