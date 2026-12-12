# Tech Spec: 보카 트레이너 MVP

PRD: `.claude/tasks/vocab-mvp/prd.md` · 공유 컨텍스트: `.claude/tasks/vocab-mvp/context.md`

## Executive Summary

템플릿 앱을 로컬 우선 단어 학습 앱으로 바꾼다. 영역은 네 가지로 나뉜다.

1. **순수 Dart 학습 엔진** (`lib/core/learning/`): Flutter와 IO에 의존하지 않는 로직. 학습일 계산(04:00 경계), 채점, FSRS 래퍼, 오늘의 계획과 출제 큐, 예문 선택, 경험치, 연속 학습일, 리그, 배지를 담당하며 모두 단위 테스트로 검증한다.
2. **콘텐츠** (`assets/data/wordbooks/nawl.json`): `rootBundle`로 읽어 Freezed 엔티티로 변환하고 앱 수명 동안 캐시한다. 데이터를 다시 만들어도 학습 기록이 유지되도록 의미·예문 ID를 **안정적인 키 기반**으로 바꾼다. 이 작업은 데이터 파이프라인 선행 작업이다.
3. **영속화** (`lib/core/database/`): **sembast**(순수 Dart NoSQL, 웹은 IndexedDB). 카드 상태, 추가 전용 학습 기록, 일일 계획, 게임화 상태, 배지, 설정, 로컬 프로필을 저장한다. IO는 `lib/common/usecase/` 아래 Riverpod 유스케이스를 통해서만 한다.
4. **기능 UI** (`lib/features/`): 온보딩, 홈(전면 재설계), 학습 세션, 단어북과 단어 상세, 기록(통계·리그·배지), 설정(백업·출처 포함). 템플릿의 이벤트·프로필 예제는 제거한다. 인증 코드는 이후 Supabase 도입을 위해 남기되 앱 흐름에서는 빠진다.

상태는 기존 패턴(`@riverpod` 노티파이어 + `AutoDisposeStateHandler`, Freezed 상태, `EventNotifier` 기반 일회성 이벤트)을 그대로 따른다. 새 패키지는 `fsrs`, `sembast`, `sembast_web`, `flutter_tts`, `file_picker`, `uuid`다. 화면 언어는 한국어 단일 로캘로 전환한다.

## System Architecture

### Component Overview

```
assets/data/wordbooks/nawl.json ──► WordbookRepository(load, cache) ──┐
                                                                       ▼
sembast DB ◄── use cases (save answer, plan, export/import) ◄── state notifiers ◄── pages
   ▲                         │
   └──── pure engine (lib/core/learning) ◄────┘   (schedule, grade, queue, xp, streak, league, badges)
```

| 영역 | 위치 | 책임 |
|---|---|---|
| 학습 엔진 | `lib/core/learning/` | 순수 함수와 클래스. 시계(`DateTime now`)와 난수는 주입받는다. |
| TTS | `lib/core/tts/` | `TtsService` 인터페이스, `FlutterTtsService`, `NoopTtsService`(Linux 또는 영어 음성 없음) |
| DB | `lib/core/database/app_database.dart`, `learning_stores.dart` | sembast `Database` 제공자(keepAlive), 스토어 정의, 스키마 버전 |
| 콘텐츠 엔티티 | `lib/common/data/entity/wordbook/` | `WordbookEntity`, `WordEntity`, `SenseEntity`, `ExampleEntity` (Freezed + json) |
| 학습 엔티티 | `lib/common/data/entity/learning/` | `CardStateEntity`, `ReviewLogEntity`, `DailyPlanEntity`, `GamificationEntity`, `EarnedBadgeEntity`, `LearningSettingsEntity`, `LocalProfileEntity`, `BackupEntity` |
| 열거형 | `lib/common/data/enum/` | `ReviewRating`, `QuestionKind`, `LeagueTier`, `BadgeId`, `SpeechRate` |
| 유스케이스 | `lib/common/usecase/wordbook/`, `lib/common/usecase/learning/` | 자산 로드, 답변 저장, 계획 생성, 일일 정산, 백업, 초기화 |
| 앱 전역 제공자 | `lib/common/provider/` | 단어북, 설정, 오늘 요약, 게임화, TTS |
| 기능 | `lib/features/<feature>/` | 페이지, 콘텐츠 위젯, 상태, 이벤트 |

### 화면과 라우트

| 라우트 | 기능 폴더 | 비고 |
|---|---|---|
| `LandingRoute` (초기) | `landing` | 인증 판단 제거. 온보딩 완료 여부만 보고 `OnboardingRoute` 또는 `RootRoute`로 이동 |
| `OnboardingRoute` | `onboarding` (신규) | 단어북 소개, 시작 구간(1-19) 선택, 로컬 프로필 생성 |
| `RootRoute` > `HomeRoute`, `WordbookRoute`, `StatsRoute`, `SettingsRoute` | `root`, `home`(재작성), `wordbook`·`stats`·`settings`(신규) | 탭 4개. 폭 600 이상이면 기존처럼 `NavigationRail` |
| `StudySessionRoute` | `study_session` (신규) | 전체 화면(`fullscreenDialog`). 탭 위에 표시 |
| `WordDetailRoute(lemma)` | `word_detail` (신규) | 단어북과 학습 결과에서 진입 |
| `AttributionRoute` | `settings/attribution` | 데이터 출처(CC BY-SA)와 `showLicensePage` 진입 |
| `DebugToolsRoute` | `debug_tools` (유지) | 설정 화면에서 develop·staging 플레이버일 때만 노출 |
| `AuthenticationRoute` | `authentication` (유지) | 라우트는 등록 상태로 두지만 MVP 흐름에서는 진입하지 않음 (향후 로그인용) |

제거: `features/events`, `features/event_detail`, `features/profile`(설정 탭이 대체), 그리고 관련 라우트와 테스트.

`RootPage`의 Supabase 세션 확인과 `app.dart` `deepLinkBuilder`의 `/root-route` 리다이렉트는 제거한다. 남겨 두면 `.env`에 Supabase가 설정된 개발 환경에서 Landing ↔ Root 무한 이동이 생긴다. `SupabaseService.initialize()`는 그대로 두며, 설정이 없으면 아무 일도 하지 않는다.

## Implementation Design

### 선행 작업: 안정적인 콘텐츠 ID (데이터 파이프라인)

현재 ID는 순서 기반(`bulk#1-1`)이라, 데이터를 다시 만들어 의미나 예문의 순서가 바뀌면 학습 기록이 엉킨다. 다음과 같이 바꾼다. **일요일 대량 생성 전에 끝내야 한다.**

- 배치 형식에 의미별 필수 필드 `key`를 추가한다. 영어 소문자 kebab-case 1~3단어이고 단어 안에서 유일해야 한다(예: `bulk`의 `majority`, `large-quantity`).
- 의미 ID는 `"{lemma}:{key}"`(예: `bulk:majority`)로 한다.
- 예문 ID는 `"{senseId}:{sha1(정규화한 en)[:10]}"`로 한다. 정규화는 소문자화와 공백 압축이다. 예문 문장을 고치면 그 예문만 새 ID가 되고, 잃는 것은 그 예문의 "마지막으로 본 시각"뿐이다.
- `tool/wordbook.py`에 `key` 검증(형식, 단어 안 유일성)을 추가하고 ID 생성 방식을 바꾼다. 테스트와 `pilot.json`(키 추가), `docs/PROJECT_GUIDELINES.md` "Wordbook Data"도 함께 갱신한다.
- 앱은 로드한 콘텐츠에 없는 의미 ID의 카드 상태를 삭제하지 않고 무시한다. 나중에 의미가 되살아나면 기록이 복원된다.

### 학습 엔진 (`lib/core/learning/`, 순수 Dart)

```dart
// study_day.dart — 하루 경계 04:00 (로컬)
class StudyDay {
  static const boundaryHour = 4;
  static String of(DateTime nowLocal) => _fmt(nowLocal.subtract(const Duration(hours: boundaryHour)));
  static String weekStartOf(String day); // 월요일 시작 주의 첫날 'yyyy-MM-dd'
}

// answer_grader.dart
enum GradeOutcome { correct, nearMiss, wrong }
GradeOutcome grade({required String input, required String answer});
// 정규화: trim, 소문자, 연속 공백 압축, 둥근 따옴표를 ' 로 치환
// nearMiss: 정답이 4글자 이상이고 Damerau-Levenshtein 거리가 1~2
```

```dart
// fsrs_scheduler.dart — fsrs 패키지 래퍼. 날 단위 스케줄(학습 단계 없음)
class SrsScheduler {
  SrsScheduler({double desiredRetention = 0.9});
  CardStateEntity introduce(String senseId, DateTime nowUtc);
  CardStateEntity review(CardStateEntity card, ReviewRating rating, DateTime nowUtc);
  double retrievability(CardStateEntity card, DateTime nowUtc);
}
// 평가 매핑: 한 번에 정답=good, 힌트·재입력 후 정답=hard, 오답=again (easy 미사용)
```

```dart
// daily_planner.dart
DailyPlanEntity planDay({required String studyDay, required int newQuota, required int dueCount});
// dueCount >= 200 → newQuota 0, > 100 → newQuota ~/ 2, 그 외 그대로. reviewCap = 200.

// queue_builder.dart
List<QueueItem> buildSession({
  required WordbookEntity wordbook, required Map<String, CardStateEntity> cards,
  required DailyPlanEntity plan, required TodayProgress progress, // 오늘 학습한 lemma, 새로 시작한 수
  required int startBand, required DateTime nowUtc, required Random random, int size = 20,
});
```

`buildSession` 규칙은 다음과 같다.

- **복습 후보**: `due <= now`인 카드를 기억 확률 오름차순으로 정렬하고, 오늘 남은 상한까지 고른다.
- **새 의미 후보**: 카드가 없는 의미. 시작 구간 이상 또는 수동으로 학습 대상에 넣은 것만, `rank`와 의미 순서대로 오늘 남은 할당량까지 고른다.
- **형제 미루기**: 오늘 이미 학습한 lemma와 이번 세션에서 이미 고른 lemma의 다른 의미는 제외한다.
- 복습과 새 의미를 비율에 맞춰 고르게 섞어 최대 `size`개를 만든다.
- 각 항목의 문항 종류: 성공 복습이 3회 이상인 카드는 `random.nextDouble() < 0.2`이면 `QuestionKind.meaning`, 아니면 `example`이다.
- 새 의미는 `QueueItem.isNew = true`로 표시해 UI가 학습 카드를 먼저 보여 준다.

```dart
// example_picker.dart
ExampleEntity pickExample(SenseEntity sense, Map<String, DateTime> seenAt, {String? lastExampleId});
// 미노출 우선, 그다음 seenAt 오래된 순. lastExampleId 제외(예문이 1개뿐이면 예외). 다른 의미의 예문은 구조상 불가.

// rewards.dart (xp_calculator + streak + league + badges)
int xpFor(AnswerSummary a);        // 10 / 5 / 재출제 3, 목표 달성 보너스 20
StreakState settleStreak(StreakState s, Iterable<DailyPlanEntity> plans, String today); // 놓친 날 보호권 소모, 7일마다 지급(최대 2)
LeagueState settleLeague(LeagueState s, Map<String, int> weeklyXp, String currentWeekStart); // 110% 승급 / 90% 미만 강등, 5단계
Set<BadgeId> evaluateBadges(BadgeInputs inputs);
```

모든 정산 함수는 멱등이다. 앱을 열 때와 답변을 저장할 때 반복 호출해도 결과가 같아야 한다.

### 데이터 모델

**콘텐츠** (`lib/common/data/entity/wordbook/`, `@freezed` + `fromJson`, 자산 JSON과 1:1)

- `WordbookEntity { id, title, attribution, license, List<WordEntity> words }` — 로드 후 `Map<String, SenseEntity> senseById`, `Map<String, WordEntity> wordByLemma` 색인을 만든다.
- `WordEntity { lemma, pos, rank, band, forms, senses }`
- `SenseEntity { id, key, ko, gloss, examples }` — 콘텐츠에서 소속 lemma를 알 수 있게 `lemma`도 둔다(빌드 스크립트가 넣음).
- `ExampleEntity { id, en, answer, answerStart, ko, koHlStart, koHlLen }`

여러 단어북에 대비해, 학습 상태는 단어북이 아니라 의미 ID에만 묶는다. 단어북 메타데이터(시작 구간, 수동 포함 목록)는 설정에 단어북 ID별로 저장한다.

**학습 데이터** (`lib/common/data/entity/learning/`, sembast에 JSON으로 저장)

| 엔티티 | sembast 스토어 / 키 | 필드 |
|---|---|---|
| `LocalProfileEntity` | `meta` / `profile` | `id`(uuid v4), `createdAt`, `accountId`(null, 향후 Supabase 사용자 ID), `schemaVersion` |
| `LearningSettingsEntity` | `meta` / `settings` | `onboarded`, `activeWordbookId`, `startBandByWordbook`, `manualIncludeSenseIds`, `dailyNewQuota`(20), `showBlankLength`(false), `retypeOnWrong`(true), `autoPlayTts`(false), `speechRate` |
| `CardStateEntity` | `card_states` / 의미 ID | `senseId`, `fsrsState`, `step`, `stability`, `difficulty`, `due`, `lastReview`, `reps`, `lapses`, `successfulReviews`, `exampleSeenAt: Map<exampleId, DateTime>`, `lastExampleId`, `updatedAt` |
| `ReviewLogEntity` | `review_logs` / uuid | `id`, `profileId`, `senseId`, `exampleId?`, `kind`, `rating?`(재출제는 null), `countsForSchedule`, `hintsUsed`, `nearMiss`, `wasNew`, `responseMs`, `xp`, `reviewedAt`(UTC), `studyDay` |
| `DailyPlanEntity` | `daily_plans` / `yyyy-MM-dd` | `studyDay`, `newQuota`, `reviewCap`, `dueAtStart`, `goalAchievedAt?`, `freezeUsed` |
| `GamificationEntity` | `meta` / `gamification` | `streak`, `bestStreak`, `freezes`, `lastSettledDay`, `tier`, `tierHistory: List<{weekStart, tier, xp, avg}>`, `lastSettledWeek` |
| `EarnedBadgeEntity` | `badges` / `BadgeId.name` | `id`, `earnedAt` |

동기화 대비 원칙은 다음과 같다.
- 모든 시각은 UTC로 저장한다.
- `review_logs`는 추가만 한다(수정·삭제 없음, 초기화와 가져오기는 예외).
- 카드 상태는 로그로 재계산할 수 있는 파생 데이터로 취급한다. `updatedAt`으로 최신을 판정한다.
- 향후 Supabase에서는 `profile.accountId`를 연결하고, 로그를 ID 기준으로 합치는 방식으로 병합한다.

테마 모드는 기존대로 SharedPreferences에 둔다. 백업에는 포함하지 않는다.

**백업 파일** (`BackupEntity`): `{ format: "vocab-trainer-backup", version: 1, exportedAt, profile, settings, cardStates[], reviewLogs[], dailyPlans[], gamification, badges[] }`. 가져오기는 `format`과 `version`을 검증한 뒤 한 트랜잭션에서 모든 스토어를 비우고 다시 채운다.

### 유스케이스와 제공자

```dart
// lib/common/usecase/wordbook/load_wordbook_use_case.dart
@Riverpod(keepAlive: true)
Future<WordbookEntity> wordbook(Ref ref);            // rootBundle → compute(jsonDecode) → 색인

// lib/common/usecase/learning/submit_answer_use_case.dart
@riverpod
Future<AnswerResult> submitAnswerUseCase(Ref ref, AnswerInput input);
// 하나의 sembast 트랜잭션: 로그 추가 + (countsForSchedule이면) 카드 상태 갱신 + 예문 노출 기록
// 커밋 후 todaySummaryProvider와 gamificationProvider를 무효화
```

그 밖의 유스케이스는 다음과 같다.
- `ensureDailyPlanUseCase(studyDay)`: 오늘 계획이 없으면 그날 시작 시점의 복습 대상 수로 생성해 고정한다.
- `settleDayUseCase()`: 앱 시작, 포그라운드 복귀, 세션 종료 때 연속 학습일·리그·배지를 정산한다.
- `buildSessionUseCase()`: 엔진의 `buildSession`에 DB 상태를 넣어 실행한다.
- `exportBackupUseCase()`, `importBackupUseCase(bytes)`, `resetLearningUseCase()`
- `updateSettingsUseCase(...)`, `completeOnboardingUseCase(startBand)`

제공자(`lib/common/provider/`)는 다음과 같다.
- `learningSettingsProvider`(keepAlive)
- `todaySummaryProvider`: 홈의 목표 링, 남은 복습과 새 의미 수, 완료 여부, 할당량을 줄인 이유
- `gamificationProvider`: 연속 학습일, 보호권, 리그, 주간 경험치
- `ttsServiceProvider`(keepAlive): 플랫폼과 영어 음성 유무에 따라 구현을 고른다.

### 기능별 상태

**학습 세션** (`study_session_state.dart`)

```dart
@freezed
sealed class StudyPhase with _$StudyPhase {
  const factory StudyPhase.intro(QueueItem item) = _Intro;          // 새 의미 학습 카드
  const factory StudyPhase.question(QueueItem item, QuestionView view, {@Default(0) int hints,
      @Default(false) bool nearMissShown}) = _Question;
  const factory StudyPhase.feedback(QueueItem item, AnswerResult result, {@Default(false) bool retypeDone}) = _Feedback;
  const factory StudyPhase.summary(SessionSummary summary) = _Summary;
}
```

`StudySessionNotifier`의 동작은 다음과 같다.
- `build()`: `buildSessionUseCase`로 큐를 만든다. 비어 있으면 바로 `summary`로 간다.
- `submit(input)`: 채점 결과가 `nearMiss`이고 아직 기회를 쓰지 않았으면 같은 문항에 머물며 이벤트를 보낸다. 그 외에는 `submitAnswerUseCase`를 호출한다.
- `useHint()`: 힌트를 최대 2개까지 공개한다.
- `confirmRetype(input)`: 오답 따라 쓰기를 확인한다.
- `next()`: 오답 항목은 세션 끝 재출제 목록에 다른 예문으로 넣는다(`countsForSchedule=false`).
- `continueSession()`: 남은 학습이 있으면 새 큐를 만든다.

일회성 이벤트(`study_session_event.dart`, `EventNotifier`)는 `nearMiss`, `saveFailed(CustomException)`, `goalAchieved`, `badgeEarned(BadgeId)`, `leaguePromoted(LeagueTier)`이다.

**홈·단어북·기록·설정·온보딩**: 각자 `*_state.dart`에 `@riverpod` 노티파이어를 두고 위 제공자를 조합한다. 단어북은 구간 필터와 검색어를 상태로 갖는다. 단어 상태 계산(미학습 / 학습 중 / 익힘 = `due - now >= 21일`)은 엔진의 순수 함수로 둔다.

### UI 메모

- **공통**: 템플릿 `AppTheme`(Material 3, 라이트·다크)를 그대로 쓴다. 넓은 화면에서는 본문 최대 폭 600을 가운데 정렬한다. 기존 `CustomAppBar`, `CustomButtonPrimary`, 스낵바, 플레이스홀더 컴포지션을 재사용한다.
- **문항 화면**:
  - 영어 예문은 `Text.rich`로 그린다. 빈칸은 밑줄 스타일의 플레이스홀더이고, 길이 표시를 켜면 글자 수만큼 `_`로 그린다. `Semantics`로 "빈칸"을 읽힌다.
  - 한국어 해석은 강조 구간에 `primaryContainer` 배경과 굵은 글씨를 함께 써서 색 외의 단서도 준다.
  - 입력은 `TextField`(`autocorrect: false`, `enableSuggestions: false`, `textCapitalization: none`, `autofocus`, `onSubmitted`)를 쓴다.
  - 웹·데스크톱 단축키: Enter 제출, Ctrl/Cmd+H 힌트, Ctrl/Cmd+Enter 다음.
- **결과 화면**: 완성된 문장, 해석, 의미 뜻과 정의, 다른 의미 목록, TTS 버튼(사용 불가면 숨김), "단어 상세" 링크.
- **홈**: 목표 링(커스텀 페인터 또는 겹친 `CircularProgressIndicator`), 학습 시작 버튼, 연속 학습일과 보호권 칩, 리그 카드. 완료 시 "새 의미 10개 더"를 보여 준다. 이 버튼은 오늘 계획의 `newQuota`를 +10 해서 저장한다.
- **기록**: 최근 14일 일별 학습량 막대(커스텀 페인터, 차트 패키지 없음), 정답률, 리그 이력, 배지 격자.

### 로컬라이제이션

- 단일 로캘 `ko`로 전환한다. `assets/localization/app_en.arb`를 한국어로 옮긴 `app_ko.arb`로 대체한다(기존 키는 번역해서 유지). `makefile`의 `--template-arb-file`을 `app_ko.arb`로 바꾸고, `MaterialApp`에 `locale: const Locale('ko')`를 지정한다.
- 모든 화면 문자열은 ARB 키로 관리한다. 콘텐츠(예문, 뜻)는 데이터에서 온다.
- `docs/PROJECT_GUIDELINES.md` "Localization And Assets" 섹션의 `app_en.arb` 설명을 같은 변경에서 갱신한다.

## Integration Points

- **자산**: `pubspec.yaml`의 `flutter.assets`에 `assets/data/wordbooks/`를 추가한다. 경로는 FlutterGen이 생성하는 `Assets.data.wordbooks.nawl`(`lib/assets/`)로 접근한다.
- **FSRS**: `fsrs: ^2.0.1`. `Scheduler(desiredRetention: 0.9, learningSteps: [], relearningSteps: [])`로 날 단위 스케줄을 쓴다. 세션 안 재출제는 앱이 따로 처리한다.
- **sembast**: `sembast: ^3.10.2`. IO 플랫폼은 `path_provider`의 앱 지원 디렉터리에 `vocab.db`를 만들고, 웹은 `sembast_web: ^2.4.7`의 `databaseFactoryWeb`을 쓴다. 테스트는 `databaseFactoryMemory`를 쓴다. 파일 선택은 조건부 import(`app_database_io.dart` / `app_database_web.dart`)로 한다.
- **TTS**: `flutter_tts: ^4.2.5`. 언어는 `en-US`, 속도는 느리게와 보통 두 단계(플랫폼별 값 보정)다. Linux와 영어 음성이 없는 기기에서는 `NoopTtsService`를 쓴다.
- **백업 파일**: `file_picker`로 다룬다. 내보내기는 `saveFile(bytes:)`(모바일·데스크톱은 저장 대화상자, 웹은 다운로드), 가져오기는 `pickFiles(withData: true)`다.
- **ID**: `uuid: ^4.7.0` (프로필, 로그).
- **오류 처리**: 저장 실패는 `CustomException.fromErrorObject`로 변환해 `saveFailed` 이벤트와 스낵바로 알리고, `Flogger.e`로 기록한다. 답변 저장이 실패하면 같은 문항에 머물러 재시도할 수 있게 한다.
- **Supabase**: 이번 범위에서는 손대지 않는다. 향후 동기화 지점은 `LocalProfileEntity.accountId`와 `review_logs`다.

## Development Sequencing

### Build Order

0. **선행 작업**
   1. 이 컨테이너에 FVM과 Flutter 3.44.0을 설치한다(`make install`). 현재 미설치 상태라 `make gen`, `analyze`, `test`를 돌릴 수 없다.
   2. 안정적 콘텐츠 ID: `tool/wordbook.py`, 테스트, `pilot.json`의 `key`, 문서, 자산 재생성
   3. `pubspec.yaml`에 의존성과 자산 경로를 추가하고 `build.yaml` 생성 대상을 확인한다(`lib/core/learning/`의 Freezed 모델이 필요하면 경로 추가).
1. **학습 엔진** (`lib/core/learning/`)과 단위 테스트: 학습일, 채점, 스케줄러, 계획, 큐, 예문 선택, 보상 정산
2. **콘텐츠**: 단어북 엔티티와 로더. 시범 자산 파싱 테스트(ID 유일성, 오프셋 일치)
3. **영속화**: DB 제공자, 스토어, 유스케이스(답변 저장 트랜잭션, 계획, 정산, 백업, 초기화)와 메모리 DB 테스트. `make gen`
4. **앱 전역 제공자**: 설정, 오늘 요약, 게임화, TTS
5. **내비게이션 골격**: Landing 단순화, 온보딩, 탭 4개 Root, 예제 기능 제거, 인증 흐름 분리, 한국어 로캘 전환. `make gen`
6. **기능 UI**: 학습 세션 → 홈 → 단어북·단어 상세 → 기록 → 설정(백업, 출처, 디버그 진입)
7. **문서와 QA**
   - `docs/PROJECT_OVERVIEW.md`의 화면·라우트 목록과 저장소 설명을 갱신한다.
   - `README.md`의 기능 설명을 갱신한다.
   - 위젯 테스트를 작성하고 Android·웹에서 수동 확인한다.

### Technical Dependencies

- Flutter SDK 3.44.0 (FVM). 컨테이너에 설치가 필요하다.
- 새 패키지 6개(`fsrs`, `sembast`, `sembast_web`, `flutter_tts`, `file_picker`, `uuid`). 모두 Dart SDK 3.12, Flutter 3.44 범위 안이다.
- 네이티브 설정: `flutter_tts`는 Android에서 TTS 서비스 조회용 `<queries>` 항목이 필요하다(패키지 문서 기준). `file_picker`는 추가 권한이 필요 없다(SAF 사용).
- 전체 단어 데이터는 앱 개발과 독립적이다. 시범 10단어로 모든 기능을 개발하고 테스트한다.

## Technical Considerations

### Main Decisions

| 결정 | 선택 | 이유 | 기각한 대안 |
|---|---|---|---|
| 로컬 DB | **sembast** | 순수 Dart라 7개 플랫폼이 같은 코드로 동작. 웹은 IndexedDB로 별도 WASM 설정이 없음. 코드 생성 없음. 데이터가 수천~수만 건 수준이라 성능 충분 | drift: 타입 안전하지만 웹에 sqlite3.wasm과 워커 자산이 필요해 Pages CI와 배포가 복잡. SharedPreferences: 로그 누적 구조에 부적합 |
| 스케줄 단위 | 날 단위 FSRS(학습 단계 없음) | 세션 끝 재출제가 단기 반복을 맡음. 하루 계획과 복습 상한이 단순해짐 | 분 단위 학습 단계: 같은 날 복습 대상이 계속 늘어 목표 링이 흔들림 |
| 큐 계산 위치 | 메모리 안 순수 함수 | 의미가 약 1,400개라 매번 전체 계산해도 수 ms. 테스트가 쉬움 | DB 질의 기반: sembast 질의 표현력이 낮고 테스트가 어려움 |
| 콘텐츠 ID | lemma + 의미 key + 문장 해시 | 데이터를 다시 만들어도 기록이 유지되고, 문장 수정의 영향이 그 예문에 국한됨 | 순서 기반 ID: 재생성 시 기록이 엉킴 |
| 상태 패턴 | 기능별 `@riverpod` AsyncNotifier + Freezed 상태 + `EventNotifier` | 템플릿 관례 그대로 | 별도 상태관리 라이브러리 |
| 저장소 계층 | 유스케이스가 스토어를 직접 사용 | 템플릿에 저장소 계층이 없음. 지침이 유스케이스 우선 | 저장소 추상화: 동기화 단계에서 필요해지면 도입 |
| 인증 코드 | 유지하되 흐름에서 분리 | 향후 Supabase 로그인 재사용 | 삭제: 다시 만들 비용 |

### Known Risks

- **FSRS 패키지 API**: `fsrs` 2.0.1의 학습 단계 비활성화 방식과 기억 확률 함수의 이름을 구현 첫 단계에서 실제 API로 확인한다. 래퍼(`SrsScheduler`) 안에 가둬 영향 범위를 제한한다.
- **TTS 편차**: 플랫폼마다 속도 값의 의미와 음성 유무가 다르다. 웹은 사용자 상호작용 뒤에만 재생이 허용되는 브라우저가 있다. 자동 재생은 정답 제출 직후 실행해 이를 만족시키고, 실패하면 조용히 무시한다.
- **웹 저장소 유실**: 브라우저 데이터를 지우면 IndexedDB가 사라진다. 설정 화면에 백업 안내 문구를 넣어 완화한다.
- **`file_picker` 웹 저장 동작**: 버전별 차이가 있을 수 있어 구현 때 웹에서 직접 확인한다. 문제가 있으면 웹만 `web` 패키지로 다운로드 링크를 만드는 방식으로 대체한다.
- **로캘 전환 영향**: 기존 위젯 테스트가 영어 문자열을 기대할 수 있다. 전환 단계에서 함께 고친다.
- **자산 크기**: 전체 단어 데이터는 약 3~5MB JSON으로 예상한다. 파싱은 `compute`(웹은 메인 스레드)로 하고 첫 실행 2초 목표를 실측한다. 넘으면 들여쓰기 없는 JSON으로 줄인다.
- **CI**: `tool/test_*.py`는 CI에서 자동 실행된다. Flutter 테스트 추가로 `fvm flutter test` 시간이 늘어나지만 엔진 테스트는 가볍다.

### Standards Compliance

- `AGENTS.md`
  - 기능은 `lib/features/<feature>/`에 두고 `*_page.dart`(얇게) / `*_page_content.dart` / `*_state.dart` / `*_event.dart` 패턴을 따른다.
  - 공용 위젯은 `lib/common/`을 먼저 쓴다. IO는 Riverpod 유스케이스로만 한다.
  - 생성 파일은 손으로 고치지 않고 `make gen`을 쓴다(`make watch` 금지).
  - 새 Markdown 파일을 만들지 않는다(이 명세와 PRD는 요청에 따른 스킬 산출물).
  - 동작이 바뀌면 같은 변경에서 `docs/` 정본을 갱신한다.
  - 서버 DB를 추가하지 않는다(SCRUM-437).
- `docs/PROJECT_GUIDELINES.md`
  - Freezed와 json 생성 대상은 `build.yaml`의 `generate_for`를 따른다. 엔티티는 `lib/common/data/entity/**`, 상태와 이벤트는 `lib/features/**`다.
  - 로컬라이제이션은 ARB에서 `lib/assets/`로 생성한다.
  - "Wordbook Data" 규칙을 지킨다(데이터는 `tool/wordbook.py build`로만 생성).
- 생성 파일은 손으로 고치지 않는다: `*.g.dart`, `*.freezed.dart`, `*.gr.dart`, `*.gen.dart`, `lib/assets/`, `assets/data/wordbooks/nawl.json`.

병합 전 검증 항목은 다음과 같다.
- `make gen`
- `fvm flutter analyze`
- `fvm flutter test`
- `python3 -m unittest discover -s tool -p 'test_*.py'`
- `python3 tool/wordbook.py build` (자산과 배치가 일치하는지)
- `fvm flutter run -t lib/main_develop.dart`로 Android와 웹 수동 확인
