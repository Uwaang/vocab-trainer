<vision>
## What are we building?
모든 학습 유스케이스 10개와 앱 전역 Riverpod 제공자 4개를 작성한다. `lib/common/usecase/learning/`에 답변 저장(트랜잭션), 계획 생성, 하루 정산, 세션 큐, 백업 내보내기/가져오기/초기화, 설정 갱신, 온보딩 완료를 구현한다.

## Why are we building it?
UI(Task 7~10)가 모두 이 유스케이스와 제공자를 통해 데이터를 읽고 쓴다. 선행되어야 한다.

## How does it connect to everything else?
- `submitAnswerUseCase`: 학습 세션의 핵심 IO 경로 (Task 7)
- `buildSessionUseCase`: 세션 큐 생성 (Task 7)
- `todaySummaryProvider`: 홈 목표 링 (Task 8)
- `gamificationProvider`: 연속 학습일, 리그 (Task 8, Task 10)
- `learningSettingsProvider`: 단어북 설정, 하루 할당량 (모든 기능)
- `ttsServiceProvider`: 학습 세션 TTS (Task 7, Task 11)

## What does success look like?
- `fvm flutter test test/common/usecase/learning/` 메모리 DB 기반 통합 테스트 통과
- `make gen` 성공
- `fvm flutter analyze` 오류 없음
</vision>

<foundation>
## Data Model
Task 2 엔티티, Task 3 엔진(AnswerGrader, SrsScheduler, DailyPlanner, QueueBuilder, ExamplePicker, rewards), Task 4 DB(appDatabaseProvider, 스토어들).

### 주요 IO 타입
```dart
// submit_answer_use_case.dart
class AnswerInput {
  final String senseId;
  final String? exampleId;
  final QuestionKind kind;
  final ReviewRating? rating;    // 재출제는 null
  final bool countsForSchedule;
  final int hintsUsed;
  final bool nearMiss;
  final bool wasNew;
  final int responseMs;
  final int xp;
  final DateTime reviewedAtUtc;
  final String studyDay;
}

class AnswerResult {
  final ReviewLogEntity log;
  final CardStateEntity? updatedCard;   // countsForSchedule=false면 null
  final bool goalAchieved;
  final Set<BadgeId> newBadges;
  final LeagueTier? newTier;            // 승급했으면 새 tier
}
```

## Dependencies
### Requires
- Task 2 (엔티티), Task 3 (엔진), Task 4 (DB, 단어북 로더)
- `uuid: ^4.7.0` (Task 1)

### Provides
- `lib/common/usecase/learning/` 유스케이스 10개
- `lib/common/provider/` 앱 전역 제공자 4개
- TTS 인터페이스 (`lib/core/tts/tts_service.dart`) 스켈레톤 (Task 11에서 완성)
</foundation>

<implementation>
## Core Behavior

### `submit_answer_use_case.dart`
```dart
@riverpod
Future<AnswerResult> submitAnswer(Ref ref, AnswerInput input) async {
  final db = await ref.read(appDatabaseProvider.future);
  // 하나의 sembast 트랜잭션:
  // 1. ReviewLogEntity 생성 → review_logs 저장
  // 2. countsForSchedule이면: 카드 상태 갱신 (introduce or review), card_states 저장
  // 3. 예문 seenAt 갱신 (카드 상태에 포함)
  // 커밋 후:
  // 4. ref.invalidate(todaySummaryProvider)
  // 5. ref.invalidate(gamificationProvider)
  // 목표 달성 판단, 배지 평가, 리그 승급 감지 후 AnswerResult 반환
}
```

### `ensure_daily_plan_use_case.dart`
```dart
@riverpod
Future<DailyPlanEntity> ensureDailyPlan(Ref ref, String studyDay) async {
  final db = await ref.read(appDatabaseProvider.future);
  final existing = /* daily_plans[studyDay] */;
  if (existing != null) return existing;
  final dueCount = /* card_states에서 due <= now 개수 */;
  final settings = await ref.read(learningSettingsProvider.future);
  final plan = planDay(studyDay: studyDay, settingsNewQuota: settings.dailyNewQuota, dueCount: dueCount);
  await dailyPlansStore.record(studyDay).put(db, plan.toJson());
  return plan;
}
```

### `settle_day_use_case.dart`
연속 학습일, 리그, 배지 멱등 정산. 앱 시작·포그라운드 복귀·세션 종료 때 호출.

### `build_session_use_case.dart`
```dart
@riverpod
Future<List<QueueItem>> buildSession(Ref ref) async {
  // 1. ensureDailyPlanUseCase 호출
  // 2. card_states 전체 로드
  // 3. review_logs에서 오늘 progress 집계
  // 4. wordbook 로드
  // 5. QueueBuilder.buildSession 호출
}
```

### `export_backup_use_case.dart`, `import_backup_use_case.dart`, `reset_learning_use_case.dart`
- 내보내기: 전체 스토어 → BackupEntity → JSON bytes
- 가져오기: bytes → JSON 검증(format, version) → 한 트랜잭션에서 스토어 clear → put
- 초기화: 모든 학습 스토어 clear (meta 스토어는 profile 유지)

### `update_settings_use_case.dart`, `complete_onboarding_use_case.dart`
설정 갱신 및 온보딩 완료 플래그 저장.

### 앱 전역 제공자 (`lib/common/provider/`)

```dart
// learning_settings_provider.dart
@Riverpod(keepAlive: true)
Future<LearningSettingsEntity> learningSettings(Ref ref) async {
  final db = await ref.read(appDatabaseProvider.future);
  final map = await metaStore.record('settings').get(db);
  if (map == null) return const LearningSettingsEntity();
  return LearningSettingsEntity.fromJson(map);
}

// today_summary_provider.dart
@riverpod
Future<TodaySummary> todaySummary(Ref ref) async {
  // 오늘 계획, 오늘 로그 집계 → 목표 링 비율, 남은 복습·신규 수, 완료 여부
}

// gamification_provider.dart
@riverpod
Future<GamificationEntity> gamification(Ref ref) async {
  // meta['gamification'] 읽기
}

// tts_provider.dart — Task 11에서 구현 완성, 여기서 인터페이스만
@Riverpod(keepAlive: true)
TtsService ttsService(Ref ref) => NoopTtsService(); // placeholder
```

`TtsService` 인터페이스 (`lib/core/tts/tts_service.dart`):
```dart
abstract interface class TtsService {
  Future<void> speak(String text);
  Future<void> stop();
  bool get isAvailable;
}

class NoopTtsService implements TtsService {
  @override Future<void> speak(String text) async {}
  @override Future<void> stop() async {}
  @override bool get isAvailable => false;
}
```

`make gen` 실행.

## Edge Cases
- `submitAnswer` DB 실패: `CustomException.fromErrorObject`로 변환, 호출부에서 `saveFailed` 이벤트 발송
- `import_backup` 버전 불일치: `BackupImportException` 발생
- `ensure_daily_plan` 중복 호출: 이미 있으면 조기 반환 (멱등)
- `today_summary` 목표 달성 판단: `plan.goalAchievedAt != null` 또는 오늘 xp가 목표 도달
</implementation>

<constraints>
## Must Have
- `submitAnswer` 가 하나의 sembast 트랜잭션
- 모든 정산 함수 멱등 (`idempotent`)
- DateTime은 항상 UTC로 저장
- `make gen` 성공

## Must NOT Have
- 위젯에서 sembast 직접 접근
- 생성 파일 직접 편집

## Follow Existing Patterns From
- `lib/core/database/shared_preferences.dart` Riverpod keepAlive 패턴
- `lib/common/provider/theme_mode_provider.dart`
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `fvm flutter test test/common/usecase/learning/` 통과 (메모리 DB)
- [ ] `submitAnswer` 트랜잭션 테스트 (로그·카드 동시 저장 확인)
- [ ] `make gen` 성공
- [ ] `fvm flutter analyze` 오류 없음

## Ready to Ship
- [ ] 유스케이스 10개 완성
- [ ] 제공자 4개 완성 (TTS는 Noop 스켈레톤)
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "유스케이스와 제공자"
- `lib/core/riverpod/event_notifier.dart`, `lib/core/riverpod/state_handler.dart`
- `lib/core/database/shared_preferences.dart`

## Codebase Location
- `lib/common/usecase/learning/`
- `lib/common/usecase/wordbook/`
- `lib/common/provider/`
- `lib/core/tts/`
- `test/common/usecase/learning/`
</context>
