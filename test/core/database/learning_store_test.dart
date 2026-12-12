import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/learning/daily_plan_entity.dart';
import 'package:flutter_app/common/data/entity/learning/earned_badge_entity.dart';
import 'package:flutter_app/common/data/entity/learning/gamification_entity.dart';
import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/data/entity/learning/local_profile_entity.dart';
import 'package:flutter_app/common/data/entity/learning/review_log_entity.dart';
import 'package:flutter_app/common/data/enum/badge_id.dart';
import 'package:flutter_app/common/data/enum/league_tier.dart';
import 'package:flutter_app/common/data/enum/question_kind.dart';
import 'package:flutter_app/common/data/enum/review_rating.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/learning_container.dart';

void main() {
  final now = DateTime.utc(2026, 3, 10, 12);
  final card = CardStateEntity(
    senseId: 'bulk:majority',
    fsrsState: 2,
    due: now.add(const Duration(days: 3)),
    updatedAt: now,
    stability: 3.2,
    difficulty: 5.1,
    lastReview: now,
    exampleSeenAt: {'bulk:majority:abc': now},
    lastExampleId: 'bulk:majority:abc',
  );
  ReviewLogEntity log(String id, String day) => ReviewLogEntity(
    id: id,
    profileId: 'p',
    senseId: 'bulk:majority',
    kind: QuestionKind.example,
    rating: ReviewRating.good,
    correct: true,
    countsForSchedule: true,
    xp: 10,
    reviewedAt: now,
    studyDay: day,
  );

  test('defaults before anything is stored', () async {
    final store = await memoryLearningStore();
    expect(await store.settings(), const LearningSettingsEntity());
    expect(await store.gamification(), const GamificationEntity());
    expect(await store.cards(), isEmpty);
  });

  test('answers store the log and the card together and read back intact', () async {
    final store = await memoryLearningStore();
    await store.recordAnswer(log: log('a', '2026-03-09'), card: card);
    await store.recordAnswer(log: log('b', '2026-03-10'));
    expect(await store.card('bulk:majority'), card);
    expect((await store.logs()).map((l) => l.id), ['a', 'b']);
    expect((await store.logs(fromDay: '2026-03-10')).map((l) => l.id), ['b']);
    expect((await store.logsOfDay('2026-03-09')).single.rating, ReviewRating.good);
  });

  test('export, reset and import', () async {
    final store = await memoryLearningStore();
    final profile = await store.ensureProfile(() => LocalProfileEntity(id: 'p', createdAt: now));
    expect(await store.ensureProfile(() => throw StateError('created twice')), profile);
    await store.saveSettings(const LearningSettingsEntity(onboarded: true, dailyNewQuota: 30));
    await store.recordAnswer(log: log('a', '2026-03-10'), card: card);
    await store.savePlan(const DailyPlanEntity(studyDay: '2026-03-10', newQuota: 30, reviewCap: 200, dueAtStart: 1));
    await store.saveGamification(
      const GamificationEntity(
        streak: 3,
        tier: LeagueTier.gold,
        tierHistory: [LeagueWeekEntity(weekStart: '2026-03-02', tier: LeagueTier.gold, xp: 90, average: 80)],
      ),
    );
    await store.saveBadges([EarnedBadgeEntity(id: BadgeId.streak7, earnedAt: now)]);

    final backup = await store.export(now: now, profile: profile);
    final restored = backup.copyWith();
    expect(restored.toJson()['format'], 'vocab-trainer-backup');

    await store.resetLearning();
    expect(await store.cards(), isEmpty);
    expect(await store.logs(), isEmpty);
    expect(await store.badges(), isEmpty);
    expect(await store.gamification(), const GamificationEntity());
    expect((await store.settings()).dailyNewQuota, 30);

    final other = await memoryLearningStore();
    await other.import(backup);
    expect(await other.export(now: now, profile: profile), backup);
  });
}
