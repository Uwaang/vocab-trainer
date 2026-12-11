<vision>
## What are we building?
`lib/features/home/`을 말해보카 스타일로 전면 재작성한다. 목표 링, 학습 시작 버튼, 연속 학습일·보호권 칩, 리그 카드, "+10 더 배우기" 버튼으로 구성된 홈 화면.

## Why are we building it?
앱의 첫 화면이자 학습 동기부여의 중심이다. 사용자가 오늘의 진행도를 한눈에 보고 학습을 시작하는 허브.

## How does it connect to everything else?
- `todaySummaryProvider` (Task 5)로 오늘 진행도 읽기
- `gamificationProvider` (Task 5)로 연속 학습일·보호권·리그 읽기
- "학습 시작" → `StudySessionRoute` push (Task 7)
- "+10 더 배우기" → `updateSettingsUseCase`로 newQuota +10 저장 (Task 5)

## What does success look like?
- 목표 링이 오늘 복습+신규 진행률을 표시
- 학습 완료 후 "+10" 버튼 표시
- `fvm flutter analyze` 오류 없음
</vision>

<foundation>
## Data Model
`todaySummaryProvider`의 `TodaySummary` 타입:
```dart
class TodaySummary {
  final int reviewDone, reviewTotal;
  final int newDone, newTotal;
  final bool goalAchieved;
  final int todayXp;
  final String? reducedReason;  // 할당량 줄인 이유 (복습 과부하)
}
```

## Dependencies
### Requires
- Task 5 완료 (`todaySummaryProvider`, `gamificationProvider`, `updateSettingsUseCase`)
- Task 6 완료 (HomeRoute 등록)
- Task 7 완료 (StudySessionRoute로 push 가능)

### Provides
- `lib/features/home/home_page.dart`
- `lib/features/home/home_page_content.dart`
- `lib/features/home/home_state.dart`
</foundation>

<implementation>
## Core Behavior

### `home_state.dart`
```dart
@freezed
class HomeState with _$HomeState {
  const factory HomeState({
    TodaySummary? todaySummary,
    GamificationEntity? gamification,
    @Default(false) bool isLoading,
  }) = _HomeState;
}

@riverpod
class HomeNotifier extends _$HomeNotifier {
  AsyncValue<HomeState> build() {
    // todaySummaryProvider + gamificationProvider 조합
  }
  Future<void> addMoreNew() async {
    // updateSettingsUseCase로 현재 newQuota + 10
    // ref.invalidate(todaySummaryProvider)
  }
}
```

### `home_page_content.dart`
레이아웃:
```
Column(
  children: [
    목표 링 (CustomPainter 또는 Stack + CircularProgressIndicator 2개)
    진행 텍스트: "복습 N/N · 신규 N/N"
    학습 시작 버튼 (CustomButtonPrimary)
    목표 완료 시: "+10 더 배우기" 버튼
    할당량 줄인 경우: 안내 텍스트
    Row(연속 학습일 칩, 보호권 칩)
    리그 카드 (현재 단계, 주간 경험치)
  ]
)
```

**목표 링** (`GoalRingPainter`):
- 바깥 고리: 복습 진행률 (`primaryColor`)
- 안쪽 고리: 신규 진행률 (`secondaryColor`)
- 중앙: 오늘 경험치 또는 완료 아이콘

**연속 학습일 칩**:
- 아이콘: 🔥, 텍스트: "N일"
- 보호권 개수 (방패 아이콘)

**리그 카드**:
- 현재 단계(LeagueTier) 아이콘, 주간 경험치
- 지난 4주 평균 대비 진행률 작은 텍스트

## Edge Cases
- 오늘 목표 없음 (첫 실행 직후): 플레이스홀더 표시, 학습 시작 버튼 항상 표시
- 세션 반환 후 홈 갱신: `ref.invalidate`가 `settleDayUseCase` 호출 → 자동 갱신
- 넓은 화면: 콘텐츠 최대 폭 600, 가운데 정렬
</implementation>

<constraints>
## Must Have
- 목표 링 CustomPainter 또는 중첩 ProgressIndicator
- 접근성: 목표 링에 `Semantics` 레이블
- IO는 유스케이스를 통해서만

## Must NOT Have
- 차트 패키지 추가
- sembast 직접 접근

## Follow Existing Patterns From
- 기존 `lib/features/home/` (참조 후 전면 재작성)
- `lib/common/` CustomButtonPrimary 재사용
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `fvm flutter analyze` 오류 없음
- [ ] 목표 링 그려짐 (0%, 50%, 100% 케이스)
- [ ] 학습 시작 버튼 → StudySessionRoute 이동

## Ready to Ship
- [ ] 목표 링 + 연속 학습일 칩 + 리그 카드 완성
- [ ] "+10 더 배우기" 버튼 목표 완료 시 표시
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "UI 메모 (홈)"
- 기존 `lib/features/home/`

## Codebase Location
- `lib/features/home/`
</context>
