<vision>
## What are we building?
`lib/features/wordbook/`에 단어 목록 화면(구간 필터, 검색, 상태 표시)과 `lib/features/word_detail/`에 단어 상세 화면(의미 목록, 카드 상태, 예문 미리보기)을 구현한다.

## Why are we building it?
학습자가 단어북을 탐색하고 개별 단어의 학습 상태를 확인하는 보조 경로. 학습 세션 결과 화면에서도 "단어 상세" 링크로 진입한다.

## How does it connect to everything else?
- `wordbookProvider` (Task 4)로 콘텐츠 읽기
- `card_states` 스토어 (Task 4)로 학습 상태 읽기
- 학습 세션 결과(Task 7) → WordDetailRoute push
- 단어북 목록에서 단어 탭 → WordDetailRoute push

## What does success look like?
- 단어 목록: 구간 필터·검색·미학습/학습 중/익힘 상태 표시
- 단어 상세: 의미별 카드 상태, 다음 복습일, 예문 1개 미리보기
- `fvm flutter analyze` 오류 없음
</vision>

<foundation>
## Data Model

### `lib/features/wordbook/wordbook_state.dart`
```dart
@freezed
class WordbookState with _$WordbookState {
  const factory WordbookState({
    @Default('') String query,
    int? bandFilter,              // null = 전체
    @Default([]) List<WordStatus> words,
  }) = _WordbookState;
}

class WordStatus {
  final WordEntity word;
  final WordLearningStatus status;  // notStarted, learning, mastered
}

enum WordLearningStatus { notStarted, learning, mastered }
// mastered = 모든 의미의 successfulReviews >= 1 AND min(due) - now >= 21일
// learning = 카드 하나라도 있으면
// notStarted = 카드 없음
```

### `lib/features/word_detail/word_detail_state.dart`
```dart
@freezed
class WordDetailState with _$WordDetailState {
  const factory WordDetailState({
    WordEntity? word,
    @Default([]) List<SenseDetail> senses,
  }) = _WordDetailState;
}

class SenseDetail {
  final SenseEntity sense;
  final CardStateEntity? card;
  final ExampleEntity? previewExample;  // 가장 최근에 본 예문 또는 첫 번째
}
```

## Dependencies
### Requires
- Task 5 완료 (`wordbookProvider`, `appDatabaseProvider`)
- Task 6 완료 (WordbookRoute, WordDetailRoute 등록)

### Provides
- `lib/features/wordbook/`
- `lib/features/word_detail/`
</foundation>

<implementation>
## Core Behavior

### 단어북 화면
- 상단: 검색 `TextField` + 구간 드롭다운 (전체, 1~19구간)
- 목록: `ListView.builder` with 단어 타일
  - 타일: lemma, pos, 첫 번째 의미 ko, 상태 칩(미학습/학습 중/익힘)
  - 상태 칩 색: 미학습(기본), 학습 중(secondary), 익힘(primary)
- 빈 상태: "일치하는 단어가 없어요"

### 단어 상세 화면
- AppBar: lemma, pos
- 의미 목록 (`ListView`):
  - 각 의미: ko, gloss
  - 카드 있으면: 다음 복습일, 성공 복습 횟수, 기억 확률(%)
  - 익힘 배지(21일 이상 후 복습)
  - 예문 미리보기 1개 (en 전체, 빈칸 없이)
- TTS 버튼 (사용 불가면 숨김, Task 11에서 연결)

### `WordbookNotifier`
```dart
@riverpod
class WordbookNotifier extends _$WordbookNotifier {
  AsyncValue<WordbookState> build();
  void setQuery(String q);
  void setBandFilter(int? band);
}
```
카드 상태 로드: `appDatabaseProvider`의 `card_states` 전체 읽기.

### `WordDetailNotifier`
```dart
@riverpod
class WordDetailNotifier extends _$WordDetailNotifier {
  AsyncValue<WordDetailState> build(String lemma);
}
```

## Edge Cases
- 검색: 대소문자 무시, lemma 및 첫 번째 의미 ko 포함 검색
- 단어 상세: 의미 카드 없으면 "미학습" 표시
- `retrievability` 계산 시 카드가 아직 소개 전(due = 미래)이면 null 또는 0% 표시
</implementation>

<constraints>
## Must Have
- WordLearningStatus 계산: `successfulReviews`, `due - now >= 21일` 기준
- 접근성: 상태 칩에 텍스트 레이블 (색만으로 구분 안 함)

## Must NOT Have
- 차트 패키지
- 생성 파일 직접 편집

## Follow Existing Patterns From
- `lib/features/study_session/study_session_state.dart` 패턴
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `make gen` 성공
- [ ] `fvm flutter analyze` 오류 없음
- [ ] 단어 목록 필터+검색 작동
- [ ] 단어 상세 → 의미 목록 표시

## Ready to Ship
- [ ] 미학습/학습 중/익힘 상태 색+텍스트로 표시
- [ ] 단어 상세에서 카드 통계 표시
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "기능별 상태 (홈·단어북…)"
- `lib/common/` 위젯 재사용

## Codebase Location
- `lib/features/wordbook/`
- `lib/features/word_detail/`
</context>
