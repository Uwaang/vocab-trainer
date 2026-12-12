<vision>
## What are we building?
`lib/features/study_session/`에 전체 화면 학습 세션 기능을 구현한다. 도입 카드 → 문항(예문/뜻) → 결과 → 세션 요약 단계 유니온 상태, `StudySessionNotifier`, 이벤트 처리, 세션 화면 UI를 포함한다.

## Why are we building it?
앱의 핵심 기능이다. 사용자가 직접 답을 입력하고 채점받는 경험이 여기에 있다.

## How does it connect to everything else?
- `buildSessionUseCase` (Task 5)로 큐 생성
- `submitAnswerUseCase` (Task 5)로 답변 저장
- `AnswerGrader.grade` (Task 3)로 채점
- `ExamplePicker` (Task 3)로 예문 선택
- 홈 화면(Task 8) "학습 시작" 버튼 → `StudySessionRoute` push
- 결과 화면 → `WordDetailRoute` (Task 9) 진입

## What does success look like?
- 세션이 열리고 큐 항목을 순서대로 출제
- 정답·근접 오답·오답 흐름 각각 올바르게 처리
- 힌트 최대 2개, 오답 따라 쓰기, 세션 끝 재출제 작동
- `fvm flutter analyze` 오류 없음
- `make gen` 성공
</vision>

<foundation>
## Data Model

### `lib/features/study_session/study_session_state.dart`
```dart
@freezed
sealed class StudyPhase with _$StudyPhase {
  const factory StudyPhase.intro(QueueItem item) = StudyPhaseIntro;
  const factory StudyPhase.question(
    QueueItem item,
    QuestionView view, {
    @Default(0) int hints,
    @Default(false) bool nearMissShown,
  }) = StudyPhaseQuestion;
  const factory StudyPhase.feedback(
    QueueItem item,
    AnswerResult result, {
    @Default(false) bool retypeDone,
  }) = StudyPhaseFeedback;
  const factory StudyPhase.summary(SessionSummary summary) = StudyPhaseSummary;
}

@freezed
class QuestionView with _$QuestionView {
  const factory QuestionView({
    required ExampleEntity? example,  // null이면 뜻 문항
    required List<String?> revealedHints,  // 공개된 힌트 글자 (null = 미공개)
    required bool showBlankLength,
  }) = _QuestionView;
}

@freezed
class SessionSummary with _$SessionSummary {
  const factory SessionSummary({
    required int totalAnswered,
    required int correctFirst,
    required int withHint,
    required int wrong,
    required int xpEarned,
  }) = _SessionSummary;
}

@riverpod
class StudySessionNotifier extends _$StudySessionNotifier {
  AsyncValue<StudyPhase> build();
}
```

### `lib/features/study_session/study_session_event.dart`
```dart
@freezed
sealed class StudySessionEvent with _$StudySessionEvent {
  const factory StudySessionEvent.nearMiss() = StudySessionNearMiss;
  const factory StudySessionEvent.saveFailed(CustomException error) = StudySessionSaveFailed;
  const factory StudySessionEvent.goalAchieved() = StudySessionGoalAchieved;
  const factory StudySessionEvent.badgeEarned(BadgeId badge) = StudySessionBadgeEarned;
  const factory StudySessionEvent.leaguePromoted(LeagueTier tier) = StudySessionLeaguePromoted;
}
```

## Dependencies
### Requires
- Task 5 완료 (유스케이스, 제공자)
- Task 6 완료 (StudySessionRoute 스켈레톤, 라우트 등록)

### Provides
- `lib/features/study_session/study_session_state.dart`
- `lib/features/study_session/study_session_event.dart`
- `lib/features/study_session/study_session_page.dart`
- `lib/features/study_session/study_session_page_content.dart`
</foundation>

<implementation>
## Core Behavior

### `StudySessionNotifier` 로직
```
build():
  1. buildSessionUseCase → queue
  2. 비어 있으면 → state = summary(빈 요약)
  3. 아니면 첫 항목 처리 → 새 의미면 intro, 아니면 question

submit(input):
  1. AnswerGrader.grade(input, answer)
  2. correct → submitAnswerUseCase(rating=good 또는 hard), → feedback
  3. nearMiss + !nearMissShown → state.nearMissShown = true, nearMiss 이벤트
  4. nearMiss + nearMissShown → submitAnswerUseCase(rating=hard), → feedback
  5. wrong → submitAnswerUseCase(rating=again), → feedback

useHint():
  힌트 1개 공개 (최대 2). state.hints += 1

confirmRetype(input):
  input == answer → retypeDone = true

next():
  1. 현재 항목이 오답이면 wrongItems에 다른 예문으로 추가
  2. 큐에서 다음 항목 가져오기
  3. 없으면 wrongItems 재출제 (countsForSchedule=false)
  4. 모두 완료 → summary

continueSession():
  buildSessionUseCase 재호출 (오늘 남은 항목)
```

### UI 구조

**`study_session_page.dart`** (`@RoutePage`):
```dart
@RoutePage()
class StudySessionPage extends ConsumerWidget {
  // EventNotifier 구독: nearMiss 스낵바, goalAchieved 애니메이션, badgeEarned 다이얼로그
  // back 버튼: 세션 중단 확인 다이얼로그
  // phase에 따라 StudySessionPageContent 렌더
}
```

**`study_session_page_content.dart`**:
- `StudyPhase.intro`: 의미 카드 (ko, gloss, 예문 2~3개 미리보기), "시작" 버튼
- `StudyPhase.question`:
  - 예문 문항: `Text.rich` 영어 예문, 빈칸 (`Semantics(label: '빈칸')`), 길이 표시 옵션
  - 뜻 문항: 한국어 뜻만 표시, 입력 필드
  - 한국어 해석: 강조 구간 `primaryContainer` 배경 + 굵은 글씨
  - `TextField(autocorrect: false, enableSuggestions: false, autofocus: true, onSubmitted: submit)`
  - 힌트 버튼 (남은 힌트 2개 표시), Enter = 제출, Ctrl/Cmd+H = 힌트
- `StudyPhase.feedback`:
  - 완성된 문장, 정답 여부 표시
  - 의미(ko, gloss), 다른 의미 목록 (해당 단어의)
  - TTS 버튼 (사용 불가면 숨김)
  - 오답 + retypeOnWrong 설정 → "따라 쓰기" 입력 필드 (retypeDone이면 "다음" 버튼)
  - "단어 상세" 링크
- `StudyPhase.summary`: 오늘 학습 결과 카드, 경험치 획득, 계속 학습 버튼

## Edge Cases
- 세션 시작 시 큐 비어 있음: "오늘 학습할 단어가 없어요" 요약 화면
- `submitAnswer` DB 실패: saveFailed 이벤트 → 스낵바 → 같은 문항 머무름
- 근접 오답: 한 번만 허용. `nearMissShown = true`로 추적
- 힌트: 2개 초과 불가. 힌트 사용 시 자동으로 `hard` 평가로 연결
- 화면 회전/Navigator pop: 세션 상태 유지 (Riverpod keepAlive는 사용 안 하고 autoDispose, 나가면 초기화)
</implementation>

<constraints>
## Must Have
- `@RoutePage` 데코레이터
- `StudyPhase` Freezed sealed union
- IO는 유스케이스를 통해서만
- `make gen` 성공

## Must NOT Have
- 직접 sembast 접근
- 생성 파일 직접 편집

## Follow Existing Patterns From
- `lib/features/profile/profile_state.dart` Freezed + Riverpod 패턴
- `lib/features/authentication/authentication_event.dart` EventNotifier 패턴
- `lib/core/riverpod/event_notifier.dart`, `lib/core/riverpod/state_handler.dart`
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `make gen` 성공
- [ ] `fvm flutter analyze` 오류 없음
- [ ] 세션 시작 → 문항 → 정답 → 결과 → 다음 흐름 연결
- [ ] nearMiss → 재입력 → 채점 흐름 연결
- [ ] 오답 → 따라 쓰기 → 세션 끝 재출제 흐름

## Ready to Ship
- [ ] 4개 StudyPhase 모두 UI 존재
- [ ] EventNotifier 이벤트 5개 연결
- [ ] 접근성: 빈칸 Semantics, 색 외 단서(배경+굵기)
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "기능별 상태 (학습 세션)", "UI 메모"
- `lib/features/profile/profile_state.dart`
- `lib/core/riverpod/event_notifier.dart`

## Codebase Location
- `lib/features/study_session/`
- `lib/common/` (CustomAppBar, CustomButtonPrimary 재사용)
</context>
