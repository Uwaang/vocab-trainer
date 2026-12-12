import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_app/common/data/enum/review_rating.dart';
import 'package:flutter_app/common/provider/gamification_provider.dart';
import 'package:flutter_app/common/provider/learning_settings_provider.dart';
import 'package:flutter_app/common/provider/today_summary_provider.dart';
import 'package:flutter_app/common/usecase/learning/add_new_quota_use_case.dart';
import 'package:flutter_app/common/usecase/learning/backup_use_case.dart';
import 'package:flutter_app/common/usecase/learning/build_session_use_case.dart';
import 'package:flutter_app/common/usecase/learning/complete_onboarding_use_case.dart';
import 'package:flutter_app/common/usecase/learning/submit_answer_use_case.dart';
import 'package:flutter_app/common/usecase/learning/update_learning_settings_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/learning_container.dart';
import '../../../helpers/learning_fixtures.dart';

void main() {
  late LearningTestHarness harness;

  setUp(() async {
    harness = LearningTestHarness(wordbook: testWordbook(), store: await memoryLearningStore(), now: DateTime(2026, 3, 10, 9));
  });

  test('onboarding stores the start band; new senses start there', () async {
    final container = harness.container();
    addTearDown(container.dispose);
    await container.read(completeOnboardingUseCaseProvider(startBand: 2).future);
    final settings = await container.read(learningSettingsProvider.future);
    expect(settings.onboarded, isTrue);
    expect(settings.startBand, 2);
    expect(await harness.store.profile(), isNotNull);
    final session = await container.read(buildSessionUseCaseProvider.future);
    expect(session.map((q) => q.sense.id), ['w3:s1', 'w4:s1', 'w5:s1', 'w6:s1']);
  });

  test('a new daily quota applies to today right away', () async {
    final container = harness.container();
    addTearDown(container.dispose);
    expect((await container.read(todaySummaryProvider.future)).newTotal, 6);

    final settings = await container.read(learningSettingsProvider.future);
    await container.read(updateLearningSettingsUseCaseProvider(settings: settings.copyWith(dailyNewQuota: 10)).future);
    // Six words exist, so the larger quota cannot add more today; a smaller one must cut today's plan.
    await container.read(updateLearningSettingsUseCaseProvider(settings: settings.copyWith(dailyNewQuota: 3)).future);
    container.invalidate(todaySummaryProvider);
    expect((await container.read(todaySummaryProvider.future)).newTotal, 3);
    expect((await container.read(learningSettingsProvider.future)).dailyNewQuota, 3);
  });

  test('finishing every item achieves the goal once and adds the bonus', () async {
    final container = harness.container();
    addTearDown(container.dispose);
    final session = await container.read(buildSessionUseCaseProvider.future);
    expect(session, hasLength(6));

    final results = <AnswerResult>[];
    for (final item in session) {
      results.add(
        await container.read(
          submitAnswerUseCaseProvider(
            input: AnswerInput(item: item, correct: true, rating: ReviewRating.good),
          ).future,
        ),
      );
    }
    expect(results.where((r) => r.goalAchieved), hasLength(1));
    expect(results.last.goalAchieved, isTrue);
    expect(results.first.log.wasNew, isTrue);
    expect(results.first.card?.lastExampleId, session.first.example?.id);

    final summary = await container.read(todaySummaryProvider.future);
    expect((summary.newDone, summary.newTotal, summary.goalAchieved, summary.todayXp), (6, 6, true, 80));
    expect(await container.read(buildSessionUseCaseProvider.future), isEmpty);

    await container.read(addNewQuotaUseCaseProvider().future);
    expect((await container.read(todaySummaryProvider.future)).goalAchieved, isTrue);

    harness.now = harness.now.add(const Duration(days: 1));
    final next = await container.read(gamificationSummaryProvider.future);
    expect(next.streak, 1);
    expect(next.weekXp, 80);
  });

  test('a retry is logged with xp but does not reschedule', () async {
    final container = harness.container();
    addTearDown(container.dispose);
    final item = (await container.read(buildSessionUseCaseProvider.future)).first;
    final wrong = await container.read(
      submitAnswerUseCaseProvider(
        input: AnswerInput(item: item, correct: false, rating: ReviewRating.again),
      ).future,
    );
    expect(wrong.log.xp, 0);
    final retry = item.asRetry(harness.wordbook.senseById[item.sense.id]!.examples.last);
    final result = await container.read(
      submitAnswerUseCaseProvider(
        input: AnswerInput(item: retry, correct: true, rating: ReviewRating.good),
      ).future,
    );
    expect(result.log.countsForSchedule, isFalse);
    expect(result.log.rating, isNull);
    expect(result.log.xp, 3);
    expect(result.card?.due, wrong.card?.due);
    expect(result.card?.reps, 1);
  });

  test('backup export and import round-trip and reject other files', () async {
    final container = harness.container();
    addTearDown(container.dispose);
    final item = (await container.read(buildSessionUseCaseProvider.future)).first;
    await container.read(
      submitAnswerUseCaseProvider(
        input: AnswerInput(item: item, correct: true, rating: ReviewRating.good),
      ).future,
    );
    final bytes = await container.read(exportBackupUseCaseProvider.future);
    expect(parseBackup(bytes).reviewLogs, hasLength(1));

    await container.read(resetLearningUseCaseProvider.future);
    expect(await harness.store.logs(), isEmpty);
    await container.read(importBackupUseCaseProvider(bytes: bytes).future);
    expect(await harness.store.logs(), hasLength(1));

    expect(() => parseBackup(Uint8List.fromList(utf8.encode('{"format": "other"}'))), throwsA(isA<BackupFormatException>()));
    expect(() => parseBackup(Uint8List.fromList([0xff, 0x00])), throwsA(isA<BackupFormatException>()));
  });

  test('the bundled wordbook parses with stable ids and matching offsets', () {
    final index = loadBundledWordbook();
    expect(index.words, isNotEmpty);
    for (final sense in index.senseById.values) {
      expect(sense.id, '${sense.lemma}:${sense.key}');
      for (final example in sense.examples) {
        expect(example.id, startsWith('${sense.id}:'));
        expect(example.en.substring(example.answerStart, example.answerStart + example.answer.length), example.answer);
        expect(example.koHlStart + example.koHlLen, lessThanOrEqualTo(example.ko.length));
      }
    }
  });
}
