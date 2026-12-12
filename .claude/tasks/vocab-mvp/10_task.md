<vision>
## What are we building?
`lib/features/stats/`에 기록 화면(14일 막대 그래프, 정답률, 리그 이력, 배지 격자)과 `lib/features/settings/`에 설정 화면(학습 설정, 백업 버튼, 출처 화면, debug_tools 진입)을 구현한다.

## Why are we building it?
사용자가 학습 이력을 확인하고 앱을 설정하는 보조 화면들. 백업 내보내기/가져오기 UI도 여기에 위치한다.

## How does it connect to everything else?
- `gamificationProvider`, `review_logs` 스토어(Task 5)로 통계 읽기
- `learningSettingsProvider`, `updateSettingsUseCase` (Task 5)로 설정 읽기·쓰기
- `exportBackupUseCase`, `importBackupUseCase`, `resetLearningUseCase` (Task 5)
- Task 11에서 file_picker 연동 완성
- `DebugToolsRoute` 진입 (기존 feature)
- `AttributionRoute` 진입 (CC BY-SA)

## What does success look like?
- 기록 화면: 14일 막대, 배지 격자 렌더링
- 설정 화면: 학습 설정 항목 토글·슬라이더, 백업 버튼(Task 11에서 연결)
- 출처 화면: CC BY-SA NAWL 출처 + showLicensePage
- `fvm flutter analyze` 오류 없음
</vision>

<foundation>
## Data Model

### `lib/features/stats/stats_state.dart`
```dart
@freezed
class StatsState with _$StatsState {
  const factory StatsState({
    @Default([]) List<DailyCount> last14Days,  // 최근 14일 일별 답변 수
    @Default(0.0) double accuracy,              // 전체 정답률
    GamificationEntity? gamification,
    @Default([]) List<EarnedBadgeEntity> badges,
  }) = _StatsState;
}

class DailyCount {
  final String studyDay;
  final int count;
}
```

### `lib/features/settings/settings_state.dart`
```dart
@freezed
class SettingsState with _$SettingsState {
  const factory SettingsState({
    LearningSettingsEntity? settings,
    @Default(false) bool isExporting,
    @Default(false) bool isImporting,
    @Default(false) bool isResetting,
  }) = _SettingsState;
}
```

## Dependencies
### Requires
- Task 5 완료 (유스케이스, 제공자)
- Task 6 완료 (StatsRoute, SettingsRoute, AttributionRoute 등록)

### Provides
- `lib/features/stats/`
- `lib/features/settings/`
- `lib/features/settings/attribution/attribution_page.dart`
</foundation>

<implementation>
## Core Behavior

### 기록 화면 (`stats_page_content.dart`)
1. **14일 막대 그래프** (`DailyBarChartPainter`):
   - `review_logs` 스토어에서 최근 14일 `studyDay`별 답변 수 집계
   - `CustomPainter`로 세로 막대, x축 날짜 레이블
2. **정답률**: `review_logs`에서 `countsForSchedule=true`인 항목의 `rating == good` 비율
3. **리그 이력**: `gamification.tierHistory` 테이블 (주차별 tier, xp, avg)
4. **배지 격자**: `GridView` with 모든 `BadgeId` 항목, 획득한 것은 채색, 아직 없으면 회색

### 설정 화면 (`settings_page_content.dart`)
섹션:
- **학습 설정**:
  - 하루 새 의미 수 (슬라이더 10~100, 10단계)
  - 빈칸 길이 표시 (스위치)
  - 오답 따라 쓰기 (스위치)
  - TTS 자동 재생 (스위치)
  - TTS 속도 (느림/보통 세그먼트)
- **데이터**:
  - 학습 기록 내보내기 (버튼, Task 11에서 연결)
  - 학습 기록 가져오기 (버튼 + 경고 텍스트, Task 11에서 연결)
  - 학습 기록 초기화 (버튼, 확인 다이얼로그)
- **앱 정보**:
  - 출처 및 라이선스 → `AttributionRoute` push
  - 디버그 도구 → `DebugToolsRoute` push (develop·staging 플레이버만 표시)
    - 플레이버 판단: `const String.fromEnvironment('APP_FLAVOR', defaultValue: 'production')`

### 출처 화면 (`attribution_page.dart`)
```
Text('NAWL Academic Vocabulary List')
Text('© 2013 Browne, Culligan & Phillips')
Text('License: CC BY-SA 4.0')
Link to https://www.newgeneralservicelist.com
TextButton('라이선스 목록 보기', onPressed: () => showLicensePage(context: context))
```

## Edge Cases
- 배지 그리드: `BadgeId.values`를 모두 표시, 아직 없는 배지는 회색 `Opacity(opacity: 0.3)`
- 학습 기록 초기화: 확인 다이얼로그 2단계 (첫 번째 → "정말요?", 두 번째 → "초기화")
- 백업 내보내기/가져오기: Task 11 전까지 버튼 비활성화(enabled: false) 또는 TODO 주석
- 디버그 도구 진입: `kDebugMode`도 개발 빌드에서 true지만 플레이버로 더 명확하게 구분
</implementation>

<constraints>
## Must Have
- 차트는 CustomPainter (외부 패키지 없음)
- 초기화 2단계 확인 다이얼로그
- Attribution 화면에 CC BY-SA NAWL 출처 명시

## Must NOT Have
- fl_chart, syncfusion 등 차트 패키지 추가
- 생성 파일 직접 편집

## Follow Existing Patterns From
- `lib/features/study_session/` Freezed 상태 패턴
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `make gen` 성공
- [ ] `fvm flutter analyze` 오류 없음
- [ ] 14일 막대 그래프 렌더링 (더미 데이터라도)
- [ ] 배지 격자 렌더링

## Ready to Ship
- [ ] 기록 화면 4개 섹션 완성
- [ ] 설정 화면 토글·슬라이더·버튼 완성
- [ ] 출처 화면 CC BY-SA 표시
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "UI 메모 (기록)"
- `lib/common/` 위젯 재사용

## Codebase Location
- `lib/features/stats/`
- `lib/features/settings/`
- `lib/features/settings/attribution/`
</context>
