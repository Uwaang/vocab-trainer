<vision>
## What are we building?
모든 Freezed 엔티티와 열거형을 작성한다. 콘텐츠 엔티티(WordbookEntity·WordEntity·SenseEntity·ExampleEntity), 학습 엔티티(CardStateEntity·ReviewLogEntity·DailyPlanEntity·GamificationEntity·EarnedBadgeEntity·LearningSettingsEntity·LocalProfileEntity·BackupEntity), 열거형 5개(ReviewRating·QuestionKind·LeagueTier·BadgeId·SpeechRate).

## Why are we building it?
학습 엔진(Task 3), DB 레이어(Task 4), 유스케이스(Task 5)가 모두 이 타입들을 임포트한다. 먼저 확정되어야 병렬 작업이 가능하다.

## How does it connect to everything else?
앱 전체의 타입 기반. sembast는 엔티티를 JSON으로 직렬화하고, 학습 엔진은 순수 Dart에서 엔티티를 받아 반환한다.

## What does success look like?
- `make gen` 성공 (모든 `.freezed.dart`, `.g.dart` 생성)
- `fvm flutter analyze` 엔티티 파일 오류 없음
</vision>

<foundation>
## Data Model

### `lib/common/data/enum/`
```dart
// review_rating.dart
enum ReviewRating { again, hard, good }  // easy 미사용

// question_kind.dart
enum QuestionKind { example, meaning }

// league_tier.dart
enum LeagueTier { bronze, silver, gold, platinum, diamond }

// badge_id.dart
enum BadgeId {
  firstWord,         // 첫 단어 학습
  streak7,           // 7일 연속
  streak30,          // 30일 연속
  band1Complete,     // 구간 1 전체 익힘
  hundredWords,      // 100 단어 익힘
  silverLeague,      // 실버 달성
  goldLeague,        // 골드 달성
}

// speech_rate.dart
enum SpeechRate { slow, normal }
```

### `lib/common/data/entity/wordbook/`
```dart
// wordbook_entity.dart
@freezed
class WordbookEntity with _$WordbookEntity {
  const factory WordbookEntity({
    required String id,
    required String title,
    required String attribution,
    required String license,
    required List<WordEntity> words,
  }) = _WordbookEntity;
  factory WordbookEntity.fromJson(Map<String, dynamic> json) => _$WordbookEntityFromJson(json);

  // 로드 후 색인 (custom getter — const factory 밖)
  // Map<String, SenseEntity> get senseById
  // Map<String, WordEntity> get wordByLemma
}

// word_entity.dart
@freezed
class WordEntity with _$WordEntity {
  const factory WordEntity({
    required String lemma,
    required String pos,
    required int rank,
    required int band,
    required List<String> forms,
    required List<SenseEntity> senses,
  }) = _WordEntity;
  factory WordEntity.fromJson(Map<String, dynamic> json) => _$WordEntityFromJson(json);
}

// sense_entity.dart
@freezed
class SenseEntity with _$SenseEntity {
  const factory SenseEntity({
    required String id,      // "{lemma}:{key}"
    required String key,
    required String lemma,   // 빌드 시 주입
    required String ko,
    required String gloss,
    required List<ExampleEntity> examples,
  }) = _SenseEntity;
  factory SenseEntity.fromJson(Map<String, dynamic> json) => _$SenseEntityFromJson(json);
}

// example_entity.dart
@freezed
class ExampleEntity with _$ExampleEntity {
  const factory ExampleEntity({
    required String id,          // "{senseId}:{sha1[:10]}"
    required String en,
    required String answer,
    required int answerStart,
    required String ko,
    required int koHlStart,
    required int koHlLen,
  }) = _ExampleEntity;
  factory ExampleEntity.fromJson(Map<String, dynamic> json) => _$ExampleEntityFromJson(json);
}
```

### `lib/common/data/entity/learning/`
```dart
// card_state_entity.dart
@freezed
class CardStateEntity with _$CardStateEntity {
  const factory CardStateEntity({
    required String senseId,
    required int fsrsState,          // 0=new,1=learning,2=review,3=relearning
    @Default(0.0) double stability,
    @Default(0.0) double difficulty,
    required DateTime due,           // UTC
    DateTime? lastReview,            // UTC
    @Default(0) int reps,
    @Default(0) int lapses,
    @Default(0) int successfulReviews,
    @Default({}) Map<String, DateTime> exampleSeenAt,  // exampleId → UTC
    String? lastExampleId,
    required DateTime updatedAt,     // UTC
  }) = _CardStateEntity;
  factory CardStateEntity.fromJson(Map<String, dynamic> json) => _$CardStateEntityFromJson(json);
}

// review_log_entity.dart
@freezed
class ReviewLogEntity with _$ReviewLogEntity {
  const factory ReviewLogEntity({
    required String id,              // uuid v4
    required String profileId,
    required String senseId,
    String? exampleId,
    required QuestionKind kind,
    ReviewRating? rating,            // 재출제는 null
    @Default(true) bool countsForSchedule,
    @Default(0) int hintsUsed,
    @Default(false) bool nearMiss,
    @Default(false) bool wasNew,
    @Default(0) int responseMs,
    @Default(0) int xp,
    required DateTime reviewedAt,   // UTC
    required String studyDay,       // 'yyyy-MM-dd'
  }) = _ReviewLogEntity;
  factory ReviewLogEntity.fromJson(Map<String, dynamic> json) => _$ReviewLogEntityFromJson(json);
}

// daily_plan_entity.dart
@freezed
class DailyPlanEntity with _$DailyPlanEntity {
  const factory DailyPlanEntity({
    required String studyDay,
    required int newQuota,
    @Default(200) int reviewCap,
    @Default(0) int dueAtStart,
    DateTime? goalAchievedAt,
    @Default(false) bool freezeUsed,
  }) = _DailyPlanEntity;
  factory DailyPlanEntity.fromJson(Map<String, dynamic> json) => _$DailyPlanEntityFromJson(json);
}

// gamification_entity.dart
@freezed
class GamificationEntity with _$GamificationEntity {
  const factory GamificationEntity({
    @Default(0) int streak,
    @Default(0) int bestStreak,
    @Default(0) int freezes,
    String? lastSettledDay,
    @Default(LeagueTier.bronze) LeagueTier tier,
    @Default([]) List<LeagueTierHistoryEntry> tierHistory,
    String? lastSettledWeek,
  }) = _GamificationEntity;
  factory GamificationEntity.fromJson(Map<String, dynamic> json) => _$GamificationEntityFromJson(json);
}

@freezed
class LeagueTierHistoryEntry with _$LeagueTierHistoryEntry {
  const factory LeagueTierHistoryEntry({
    required String weekStart,
    required LeagueTier tier,
    required int xp,
    required double avg,
  }) = _LeagueTierHistoryEntry;
  factory LeagueTierHistoryEntry.fromJson(Map<String, dynamic> json) => _$LeagueTierHistoryEntryFromJson(json);
}

// earned_badge_entity.dart
@freezed
class EarnedBadgeEntity with _$EarnedBadgeEntity {
  const factory EarnedBadgeEntity({
    required BadgeId id,
    required DateTime earnedAt,
  }) = _EarnedBadgeEntity;
  factory EarnedBadgeEntity.fromJson(Map<String, dynamic> json) => _$EarnedBadgeEntityFromJson(json);
}

// learning_settings_entity.dart
@freezed
class LearningSettingsEntity with _$LearningSettingsEntity {
  const factory LearningSettingsEntity({
    @Default(false) bool onboarded,
    @Default('nawl') String activeWordbookId,
    @Default({}) Map<String, int> startBandByWordbook,
    @Default([]) List<String> manualIncludeSenseIds,
    @Default(20) int dailyNewQuota,
    @Default(false) bool showBlankLength,
    @Default(true) bool retypeOnWrong,
    @Default(false) bool autoPlayTts,
    @Default(SpeechRate.normal) SpeechRate speechRate,
  }) = _LearningSettingsEntity;
  factory LearningSettingsEntity.fromJson(Map<String, dynamic> json) => _$LearningSettingsEntityFromJson(json);
}

// local_profile_entity.dart
@freezed
class LocalProfileEntity with _$LocalProfileEntity {
  const factory LocalProfileEntity({
    required String id,          // uuid v4
    required DateTime createdAt, // UTC
    String? accountId,           // 향후 Supabase user ID
    @Default(1) int schemaVersion,
  }) = _LocalProfileEntity;
  factory LocalProfileEntity.fromJson(Map<String, dynamic> json) => _$LocalProfileEntityFromJson(json);
}

// backup_entity.dart
@freezed
class BackupEntity with _$BackupEntity {
  const factory BackupEntity({
    @Default('vocab-trainer-backup') String format,
    @Default(1) int version,
    required DateTime exportedAt,
    required LocalProfileEntity profile,
    required LearningSettingsEntity settings,
    required List<CardStateEntity> cardStates,
    required List<ReviewLogEntity> reviewLogs,
    required List<DailyPlanEntity> dailyPlans,
    required GamificationEntity gamification,
    required List<EarnedBadgeEntity> badges,
  }) = _BackupEntity;
  factory BackupEntity.fromJson(Map<String, dynamic> json) => _$BackupEntityFromJson(json);
}
```

## Dependencies
### Requires
- Task 1 완료 (`pubspec.yaml` 패키지 추가 및 `fvm flutter pub get`)

### Provides
- 위 모든 Freezed 엔티티 및 열거형 타입
</foundation>

<implementation>
## Core Behavior

1. 열거형 5개 작성 (`lib/common/data/enum/`) — 코드 생성 불필요, 순수 Dart enum
2. 콘텐츠 엔티티 4개 작성 (`lib/common/data/entity/wordbook/`) — `@freezed` + `fromJson`
3. 학습 엔티티 8개 작성 (`lib/common/data/entity/learning/`) — `@freezed` + `fromJson`
4. `WordbookEntity`에 `const` 팩토리 외부에 색인 헬퍼 getter 추가:
   ```dart
   // const factory 아래에 추가 (freezed custom getter 패턴)
   Map<String, SenseEntity> get senseById {
     return {for (final w in words) for (final s in w.senses) s.id: s};
   }
   Map<String, WordEntity> get wordByLemma {
     return {for (final w in words) w.lemma: w};
   }
   ```
5. `make gen` 실행

## Edge Cases
- `Map<String, DateTime>` (exampleSeenAt): sembast JSON 직렬화 시 DateTime을 ISO 8601 문자열로 직렬화해야 한다. `fromJson`에서 `Map<String, dynamic>` → `Map<String, DateTime>` 변환. 필요 시 `@JsonConverter` 사용.
- `LeagueTier` enum이 JSON에 소문자 문자열로 저장되도록 `@JsonEnum(valueField: 'name')` 또는 케이스 변환 적용.
</implementation>

<constraints>
## Must Have
- 모든 엔티티 `@freezed` + `fromJson`/`toJson`
- `make gen` 성공
- DateTime 필드는 모두 UTC 의미 (문서 주석)

## Must NOT Have
- IO, Flutter SDK, Riverpod 임포트 (엔티티는 순수 dart:core)
- 생성 파일 직접 편집

## Follow Existing Patterns From
- `lib/common/data/entity/` 기존 엔티티 패턴
- `lib/features/profile/profile_state.dart` Freezed 사용 패턴
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `make gen` 성공, 생성 파일 오류 없음
- [ ] `fvm flutter analyze` 엔티티 파일 오류 없음
- [ ] `WordbookEntity.senseById` / `wordByLemma` getter 작동

## Ready to Ship
- [ ] 열거형 5개, 콘텐츠 엔티티 4개, 학습 엔티티 8개 완성
- [ ] 모든 엔티티 `fromJson` / `toJson` 지원
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "데이터 모델" 섹션
- `lib/common/data/entity/` 기존 파일

## Codebase Location
- `lib/common/data/enum/`
- `lib/common/data/entity/wordbook/`
- `lib/common/data/entity/learning/`
</context>
