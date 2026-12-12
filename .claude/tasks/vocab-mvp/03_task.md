<vision>
## What are we building?
`lib/core/learning/`에 순수 Dart 학습 엔진을 작성한다. Flutter, IO, Riverpod 의존 없이 테스트 가능한 함수·클래스 7개와 단위 테스트를 함께 작성한다.

## Why are we building it?
채점, 스케줄, 큐 구성, 보상 계산 등 핵심 비즈니스 로직이다. 순수 함수로 만들어야 단위 테스트로 충분히 검증하고, UI와 DB가 완성되기 전에 로직 오류를 잡을 수 있다.

## How does it connect to everything else?
Task 5의 `buildSessionUseCase`, `submitAnswerUseCase`, `settleDayUseCase`가 이 엔진을 호출한다. Task 7 학습 세션 상태도 `AnswerGrader`와 `SrsScheduler`를 간접 사용한다.

## What does success look like?
- `fvm flutter test test/core/learning/` 모두 통과
- `fvm flutter analyze` 오류 없음
</vision>

<foundation>
## Data Model
Task 2의 엔티티 타입(`CardStateEntity`, `ReviewRating`, `QuestionKind` 등)을 임포트해 사용.

새로 정의하는 보조 타입 (엔진 내부):
```dart
// queue_builder.dart
class QueueItem {
  final SenseEntity sense;
  final ExampleEntity? example;   // QuestionKind.meaning이면 null
  final QuestionKind kind;
  final bool isNew;
  const QueueItem({required this.sense, this.example, required this.kind, required this.isNew});
}

// rewards.dart
class AnswerSummary {
  final ReviewRating? rating;    // 재출제는 null
  final bool countsForSchedule;
  final bool wasGoalAchieved;
  const AnswerSummary({this.rating, required this.countsForSchedule, this.wasGoalAchieved = false});
}

class StreakState {
  final int streak, bestStreak, freezes;
  final String? lastSettledDay;
  const StreakState({required this.streak, required this.bestStreak, required this.freezes, this.lastSettledDay});
}

class LeagueState {
  final LeagueTier tier;
  final List<LeagueTierHistoryEntry> tierHistory;
  final String? lastSettledWeek;
  const LeagueState({required this.tier, required this.tierHistory, this.lastSettledWeek});
}

class BadgeInputs {
  final int totalMastered;        // successfulReviews >= 3이고 due - now >= 21일
  final int currentStreak;
  final LeagueTier currentTier;
  final Set<BadgeId> alreadyEarned;
  final bool firstWordToday;
  const BadgeInputs({...});
}

class TodayProgress {
  final Set<String> studiedLemmas;   // 오늘 이미 학습한 lemma
  final int newStartedCount;         // 오늘 새로 시작한 의미 수
  const TodayProgress({required this.studiedLemmas, required this.newStartedCount});
}
```

## Dependencies
### Requires
- Task 2 완료 (엔티티 타입)
- `fsrs: ^2.0.1` 패키지 (Task 1)

### Provides
- `lib/core/learning/` 엔진 파일 7개
- `test/core/learning/` 단위 테스트
</foundation>

<implementation>
## Core Behavior

### `study_day.dart`
```dart
class StudyDay {
  static const int boundaryHour = 4;
  static String of(DateTime nowLocal) {
    final shifted = nowLocal.subtract(const Duration(hours: boundaryHour));
    return '${shifted.year}-${shifted.month.toString().padLeft(2,'0')}-${shifted.day.toString().padLeft(2,'0')}';
  }
  static String weekStartOf(String day) {
    // 'yyyy-MM-dd' → 해당 주 월요일
    final d = DateTime.parse(day);
    final monday = d.subtract(Duration(days: d.weekday - 1));
    return StudyDay._fmt(monday);
  }
  static String _fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
}
```

### `answer_grader.dart`
```dart
enum GradeOutcome { correct, nearMiss, wrong }

GradeOutcome grade({required String input, required String answer}) {
  String normalize(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll('‘', "'").replaceAll('’', "'");
  final a = normalize(input), b = normalize(answer);
  if (a == b) return GradeOutcome.correct;
  if (b.length >= 4 && _dld(a, b) <= 2) return GradeOutcome.nearMiss;
  return GradeOutcome.wrong;
}

int _dld(String s, String t); // Damerau-Levenshtein 거리 (순수 Dart)
```

### `fsrs_scheduler.dart`
```dart
class SrsScheduler {
  SrsScheduler({this.desiredRetention = 0.9});
  final double desiredRetention;

  CardStateEntity introduce(String senseId, DateTime nowUtc);
  CardStateEntity review(CardStateEntity card, ReviewRating rating, DateTime nowUtc);
  double retrievability(CardStateEntity card, DateTime nowUtc);
}
```
- `fsrs` 패키지의 `Scheduler` 래핑. 실제 API 이름은 패키지 소스에서 확인 후 맞춤.
- 평가 매핑: `again`→Rating.again, `hard`→Rating.hard, `good`→Rating.good (easy 미사용)
- 날 단위: `Scheduler(desiredRetention: 0.9, learningSteps: [], relearningSteps: [])`

### `daily_planner.dart`
```dart
DailyPlanEntity planDay({
  required String studyDay,
  required int settingsNewQuota,
  required int dueCount,
}) {
  int newQuota = settingsNewQuota;
  if (dueCount >= 200) newQuota = 0;
  else if (dueCount > 100) newQuota = settingsNewQuota ~/ 2;
  return DailyPlanEntity(studyDay: studyDay, newQuota: newQuota, reviewCap: 200, dueAtStart: dueCount);
}
```

### `queue_builder.dart`
```dart
List<QueueItem> buildSession({
  required WordbookEntity wordbook,
  required Map<String, CardStateEntity> cards,
  required DailyPlanEntity plan,
  required TodayProgress progress,
  required int startBand,
  required DateTime nowUtc,
  required Random random,
  int size = 20,
});
```
규칙:
1. 복습 후보: `due <= nowUtc`인 카드 → `retrievability` 오름차순 정렬 → `plan.reviewCap - progress.reviewedCount`까지
2. 새 의미 후보: 카드 없는 의미, `band >= startBand` 또는 `manualInclude`, rank·의미 순서, `plan.newQuota - progress.newStartedCount`까지
3. 형제 미루기: `progress.studiedLemmas`에 있거나 이미 고른 lemma의 다른 의미 제외
4. 복습과 새 의미를 고르게 섞어 `size`까지
5. 성공 복습 3회 이상 + `random.nextDouble() < 0.2` → `QuestionKind.meaning` (example=null)

### `example_picker.dart`
```dart
ExampleEntity pickExample(SenseEntity sense, Map<String, DateTime> seenAt, {String? lastExampleId}) {
  // 1. lastExampleId 제외 (예문 1개면 예외)
  // 2. 미노출 우선 (seenAt에 없는 것)
  // 3. seenAt 가장 오래된 것
}
```

### `rewards.dart`
```dart
int xpFor(AnswerSummary a) {
  if (!a.countsForSchedule) return 3;   // 재출제
  return switch (a.rating) {
    ReviewRating.again => 0,
    ReviewRating.hard => 5,
    ReviewRating.good => 10,
    null => 0,
  } + (a.wasGoalAchieved ? 20 : 0);
}

StreakState settleStreak(StreakState s, Iterable<DailyPlanEntity> plans, String today);
// - 최근 N일 plans 순회하여 missed일 계산
// - missed일마다 freeze 소모 (있으면), 없으면 streak 리셋
// - 7의 배수 streak에서 freeze +1 (최대 2)

LeagueState settleLeague(LeagueState s, Map<String, int> weeklyXp, String currentWeekStart);
// - 지난 4주 평균 avg 계산
// - currentWeek xp vs avg: >= 110% → 승급, < 90% → 강등
// - 5단계: bronze < silver < gold < platinum < diamond (경계 wrap)

Set<BadgeId> evaluateBadges(BadgeInputs inputs);
```

## Edge Cases
- `fsrs` API 불일치 시: 래퍼 `SrsScheduler` 안에서만 처리, 호출부에는 영향 없음
- Damerau-Levenshtein: UTF-16 코드 유닛 기반으로 구현 (Dart String)
- `buildSession` 큐가 비어 있으면 빈 리스트 반환 (유효한 결과)
</implementation>

<constraints>
## Must Have
- Flutter / IO / Riverpod 임포트 없음
- 모든 public 함수·클래스 단위 테스트
- `AnswerGrader.grade` case insensitive, whitespace normalize

## Must NOT Have
- sembast, file_picker 등 패키지 임포트
- 생성 파일 직접 편집

## Follow Existing Patterns From
- `lib/core/riverpod/event_notifier.dart` 스타일 (간결한 클래스)
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `fvm flutter test test/core/learning/` 모두 통과
- [ ] `StudyDay.of` 경계값 테스트 (03:59 → 전날, 04:00 → 당일)
- [ ] `AnswerGrader.grade` nearMiss 경계 테스트
- [ ] `buildSession` 형제 미루기 테스트
- [ ] `settleStreak` freeze 소모·지급 테스트
- [ ] `settleLeague` 승급·강등 테스트

## Ready to Ship
- [ ] 엔진 7개 파일 완성
- [ ] 단위 테스트 커버리지 엔진 주요 경로 전체
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "학습 엔진" 섹션
- `fsrs` pub.dev 패키지 소스/README

## Codebase Location
- `lib/core/learning/`
- `test/core/learning/`
- `lib/common/data/entity/` (Task 2 산출물)
</context>
