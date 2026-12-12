import 'package:flutter_app/common/data/entity/learning/backup_entity.dart';
import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/common/data/entity/learning/daily_plan_entity.dart';
import 'package:flutter_app/common/data/entity/learning/earned_badge_entity.dart';
import 'package:flutter_app/common/data/entity/learning/gamification_entity.dart';
import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/data/entity/learning/local_profile_entity.dart';
import 'package:flutter_app/common/data/entity/learning/review_log_entity.dart';
import 'package:sembast/sembast.dart';

/// Typed access to the learning records. Values are stored as the entities' JSON.
class LearningStore {
  LearningStore(this._db);

  final Database _db;

  static final _meta = stringMapStoreFactory.store('meta');
  static final _cards = stringMapStoreFactory.store('card_states');
  static final _logs = stringMapStoreFactory.store('review_logs');
  static final _plans = stringMapStoreFactory.store('daily_plans');
  static final _badges = stringMapStoreFactory.store('badges');

  static const _profileKey = 'profile';
  static const _settingsKey = 'settings';
  static const _gamificationKey = 'gamification';

  Future<LocalProfileEntity?> profile() async => _read(_meta.record(_profileKey), LocalProfileEntity.fromJson);

  /// Returns the profile, creating it with [create] on first use.
  Future<LocalProfileEntity> ensureProfile(LocalProfileEntity Function() create) async {
    final existing = await profile();
    if (existing != null) return existing;
    final created = create();
    await _meta.record(_profileKey).put(_db, created.toJson());
    return created;
  }

  Future<LearningSettingsEntity> settings() async =>
      await _read(_meta.record(_settingsKey), LearningSettingsEntity.fromJson) ?? const LearningSettingsEntity();

  Future<void> saveSettings(LearningSettingsEntity settings) => _meta.record(_settingsKey).put(_db, settings.toJson());

  Future<GamificationEntity> gamification() async =>
      await _read(_meta.record(_gamificationKey), GamificationEntity.fromJson) ?? const GamificationEntity();

  Future<void> saveGamification(GamificationEntity value) => _meta.record(_gamificationKey).put(_db, value.toJson());

  Future<Map<String, CardStateEntity>> cards() async {
    final records = await _cards.find(_db);
    return {for (final r in records) r.key: CardStateEntity.fromJson(_json(r.value))};
  }

  Future<CardStateEntity?> card(String senseId) => _read(_cards.record(senseId), CardStateEntity.fromJson);

  /// Logs whose study day is [fromDay] or later; all logs when [fromDay] is null.
  Future<List<ReviewLogEntity>> logs({String? fromDay}) async {
    final finder = Finder(
      filter: fromDay == null ? null : Filter.greaterThanOrEquals('studyDay', fromDay),
      sortOrders: [SortOrder('reviewedAt')],
    );
    final records = await _logs.find(_db, finder: finder);
    return [for (final r in records) ReviewLogEntity.fromJson(_json(r.value))];
  }

  Future<List<ReviewLogEntity>> logsOfDay(String studyDay) async {
    final records = await _logs.find(_db, finder: Finder(filter: Filter.equals('studyDay', studyDay)));
    return [for (final r in records) ReviewLogEntity.fromJson(_json(r.value))];
  }

  Future<DailyPlanEntity?> plan(String studyDay) => _read(_plans.record(studyDay), DailyPlanEntity.fromJson);

  Future<Map<String, DailyPlanEntity>> plans() async {
    final records = await _plans.find(_db);
    return {for (final r in records) r.key: DailyPlanEntity.fromJson(_json(r.value))};
  }

  Future<void> savePlan(DailyPlanEntity plan) => _plans.record(plan.studyDay).put(_db, plan.toJson());

  Future<void> savePlans(Iterable<DailyPlanEntity> plans) => _db.transaction((txn) async {
    for (final plan in plans) {
      await _plans.record(plan.studyDay).put(txn, plan.toJson());
    }
  });

  Future<List<EarnedBadgeEntity>> badges() async {
    final records = await _badges.find(_db);
    return [for (final r in records) EarnedBadgeEntity.fromJson(_json(r.value))];
  }

  Future<void> saveBadges(Iterable<EarnedBadgeEntity> badges) => _db.transaction((txn) async {
    for (final badge in badges) {
      await _badges.record(badge.id.name).put(txn, badge.toJson());
    }
  });

  /// Appends [log] and stores [card] (when given) in one transaction.
  Future<void> recordAnswer({required ReviewLogEntity log, CardStateEntity? card}) => _db.transaction((txn) async {
    await _logs.record(log.id).add(txn, log.toJson());
    if (card != null) await _cards.record(card.senseId).put(txn, card.toJson());
  });

  Future<BackupEntity> export({required DateTime now, required LocalProfileEntity profile}) async => BackupEntity(
    exportedAt: now.toUtc(),
    profile: profile,
    settings: await settings(),
    cardStates: (await cards()).values.toList(),
    reviewLogs: await logs(),
    dailyPlans: (await plans()).values.toList(),
    gamification: await gamification(),
    badges: await badges(),
  );

  /// Replaces every record with the contents of [backup].
  Future<void> import(BackupEntity backup) => _db.transaction((txn) async {
    for (final store in [_meta, _cards, _logs, _plans, _badges]) {
      await store.delete(txn);
    }
    await _meta.record(_profileKey).put(txn, backup.profile.toJson());
    await _meta.record(_settingsKey).put(txn, backup.settings.toJson());
    await _meta.record(_gamificationKey).put(txn, backup.gamification.toJson());
    for (final card in backup.cardStates) {
      await _cards.record(card.senseId).put(txn, card.toJson());
    }
    for (final log in backup.reviewLogs) {
      await _logs.record(log.id).put(txn, log.toJson());
    }
    for (final plan in backup.dailyPlans) {
      await _plans.record(plan.studyDay).put(txn, plan.toJson());
    }
    for (final badge in backup.badges) {
      await _badges.record(badge.id.name).put(txn, badge.toJson());
    }
  });

  /// Deletes learning progress, keeping the profile and the settings.
  Future<void> resetLearning() => _db.transaction((txn) async {
    for (final store in [_cards, _logs, _plans, _badges]) {
      await store.delete(txn);
    }
    await _meta.record(_gamificationKey).delete(txn);
  });

  Future<T?> _read<T>(RecordRef<String, Map<String, Object?>> record, T Function(Map<String, dynamic>) fromJson) async {
    final value = await record.get(_db);
    return value == null ? null : fromJson(_json(value));
  }

  static Map<String, dynamic> _json(Map<String, Object?> value) => Map<String, dynamic>.from(value);
}
