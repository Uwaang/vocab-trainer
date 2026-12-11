# Implementation Tasks for 보카 트레이너 MVP

## Overview
템플릿 앱을 로컬 우선 단어 학습 앱으로 변환한다. 순수 Dart 학습 엔진, sembast 영속화, 콘텐츠 파이프라인 개선, 기능별 UI 4개로 구성된다.

## Task List

### Phase 0: Pipeline Prerequisite
- [ ] 0 — Stable content IDs: `tool/wordbook.py`에 `key` 필드 도입. 의미 ID `{lemma}:{key}`, 예문 ID `{senseId}:{sha1[:10]}` 방식으로 전환. 테스트·`pilot.json`·문서 갱신, 자산 재생성.

### Phase 1: Foundation (data layer)
- [ ] 1 — Project config: `pubspec.yaml` 패키지 6개 추가(`fsrs`, `sembast`, `sembast_web`, `flutter_tts`, `file_picker`, `uuid`), `assets/data/wordbooks/` 자산 경로, `build.yaml` generate_for 확인, `app_ko.arb` 로캘 파일 작성, `makefile` 로캘 명령 갱신.
- [ ] 2 — Entities + enums: `lib/common/data/enum/` 열거형 5개(ReviewRating, QuestionKind, LeagueTier, BadgeId, SpeechRate) + `lib/common/data/entity/wordbook/` 엔티티 4개 + `lib/common/data/entity/learning/` 엔티티 8개 (모두 `@freezed` + json). `make gen`.
- [ ] 3 — Learning engine + tests: `lib/core/learning/` 순수 Dart 7개 파일(study_day, answer_grader, fsrs_scheduler, daily_planner, queue_builder, example_picker, rewards) + `test/core/learning/` 단위 테스트.
- [ ] 4 — DB layer + wordbook loader: `lib/core/database/` sembast 설정 (app_database + _io/_web + stores) + `lib/common/usecase/wordbook/load_wordbook_use_case.dart` (rootBundle 로드, compute 파싱, 색인 생성).
- [ ] 5 — Learning use cases + app providers: 학습 유스케이스 10개(submit_answer, ensure_daily_plan, settle_day, build_session, export_backup, import_backup, reset_learning, update_settings, complete_onboarding, TTS init) + 앱 전역 제공자 4개(learningSettings, todaySummary, gamification, tts). `make gen`.

### Phase 2: Core Implementation (state + UI)
- [ ] 6 — Navigation skeleton + onboarding + locale: Landing 단순화(온보딩 여부만), OnboardingRoute 신규, Root 탭 4개(Home/Wordbook/Stats/Settings), features/events·event_detail·profile 제거, auth 흐름 분리, app_en.arb → app_ko.arb, `locale: const Locale('ko')`, `app_router.dart` 갱신. `make gen`.
- [ ] 7 — Study session: `lib/features/study_session/` — `StudyPhase` Freezed 유니온 상태, `StudySessionNotifier`, 이벤트(nearMiss/saveFailed/goalAchieved/badgeEarned/leaguePromoted), 풀스크린 페이지(intro 카드→문항→결과→세션 요약). `make gen`.
- [ ] 8 — Home screen redesign: `lib/features/home/` 전면 재작성 — 목표 링(CustomPainter), 학습 시작 버튼, 연속 학습일·보호권 칩, 리그 카드, 완료 후 "+10" 버튼.
- [ ] 9 — Wordbook screen + word detail: `lib/features/wordbook/` 구간 필터·검색 목록(미학습/학습 중/익힘 상태 표시) + `lib/features/word_detail/` 단어 상세(의미 목록, 카드 상태, 단어북 진입·학습 결과 연결).
- [ ] 10 — Stats + settings screens: `lib/features/stats/` (14일 막대 그래프 CustomPainter, 정답률, 리그 이력, 배지 격자) + `lib/features/settings/` (설정 목록, 백업 내보내기/가져오기 UI, debug_tools 진입 develop·staging만) + `lib/features/settings/attribution/` (CC BY-SA, showLicensePage).

### Phase 3: Integration
- [ ] 11 — TTS + backup file I/O: `lib/core/tts/` TtsService 인터페이스 + FlutterTtsService + NoopTtsService(Linux/음성 없음), Android `AndroidManifest.xml` `<queries>` 추가, `file_picker` 연동(내보내기 saveFile, 가져오기 pickFiles), 설정 화면 백업 버튼 연결.
- [ ] 12 — Docs update: `docs/PROJECT_OVERVIEW.md` 화면·라우트 목록 갱신, `README.md` 기능 설명 갱신.

## Dependency Graph
```
0 (독립)
1 → 2 → 3 (병렬 가능)
         ↓
1 → 2 → 4 → 5 → 6 → 7 (병렬 가능)
                     8
                     9
                    10
                     ↓
                    11 (7, 10 필요)
                     ↓
                    12
```

Tasks 3 and 4 can run in parallel after task 2.
Tasks 7, 8, 9, 10 can run in parallel after task 6.
Task 11 requires tasks 7 and 10.
Task 12 requires all UI tasks complete.
