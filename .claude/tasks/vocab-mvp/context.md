# Vocab MVP — Spec Context

## Feature Name
vocab-mvp

## Problem Statement
토플을 준비하는 한국어 사용자가 학술 어휘를 문맥 속에서 직접 입력하며 오래 기억하도록 돕는다. 기존 앱은 단어마다 예문이 같아 예문을 외우게 되고, 예문을 바꾸면 다의어가 섞이는 문제가 있다.

## Target Platforms
Android, web (품질 보장); iOS, macOS, Windows, Linux (CI 빌드 유지)

## Key Product Decisions
- 학습 단위는 의미(단어 + 뜻). 의미마다 예문 6개를 회전하고 다른 의미의 예문은 절대 출제하지 않음
- 예문 빈칸 직접 입력(예문에 쓰인 형태 그대로), 한국어 해석 강조, 앞 글자 힌트(최대 2글자), 오타 재입력 기회, 오답 따라 쓰기, 세션 끝 재출제
- 3회 이상 맞힌 의미는 약 1/5 확률로 예문 없는 뜻 문항
- FSRS(`fsrs` 패키지, 유지율 90%), 하루 경계 04:00, 새 의미 기본 20개(10-100), 복습 상한 200, 같은 단어의 형제 의미 같은 날 미루기
- 평가 매핑: 힌트 없이 정답=알맞음, 힌트/재입력 정답=어려움, 오답=다시; 쉬움 미사용
- 단어북 1개(NAWL), 시작 구간 선택, 여러 단어북 대비 구조, 익힘 = 다음 복습까지 21일 이상
- 동기부여: 목표 링, 연속 학습일 + 보호권(7일마다 1개, 최대 2개), 경험치, 지난 4주 평균과 겨루는 주간 리그 5단계, 배지
- 기기 내장 TTS(`flutter_tts`), 교체 가능 구조, Linux에서 숨김
- 로그인 없이 시작, 로컬 우선·오프라인, 서버 DB 없음(SCRUM-437); 이후 Supabase Auth/동기화를 고려해 콘텐츠 ID 기준 기록, 추가 전용 학습 로그, 로컬 사용자 프로필
- 홈은 말해보카 스타일로 새로 디자인, 템플릿 Material 3 테마 유지, 하단 탭: 홈/단어북/기록/설정, 화면 언어 한국어만
- 앱 내 CC BY-SA 4.0 출처 표시
- 학습 기록 파일 내보내기/가져오기 포함(웹 저장소 삭제 대비), 경험치·리그 기준은 초기값으로 시작, 하루 경계 04:00 확정

## Out of Scope
- 로그인·계정·서버 동기화 (대비 설계만)
- 음성 입력, 발음 평가, AI 회화
- 실제 멀티플레이 리그, 친구, 결제, 광고
- CSV/Anki 가져오기, 읽기 기반 단어 수집, 레벨 진단, 복습 알림
- 문법·리스닝 등 어휘 외 영역, NAWL 외 단어북, 영어 화면 언어, 스토어 배포

## Open Questions
- 데이터 재생성에도 유지되는 안정적 의미·예문 ID 방식 (techspec에서 결정)
- 디버그 도구 화면을 개발 빌드에만 남길지 (techspec에서 결정)

## Technical Decisions (from techspec)

### Key Architectural Decisions
- State model: 기능별 `@riverpod` AsyncNotifier + Freezed 상태(학습 세션은 intro/question/feedback/summary 단계 유니온) + `EventNotifier` 일회성 이벤트
- Learning engine: `lib/core/learning/` 순수 Dart(학습일 04:00, 채점·근접 오답, FSRS 래퍼 날 단위·학습 단계 없음, 일일 계획, 세션 큐·형제 미루기, 예문 선택, 경험치·연속 학습일·리그·배지 멱등 정산)
- Data sources: 단어북은 `assets/data/wordbooks/nawl.json`을 rootBundle로 읽어 keepAlive 캐시; 학습 데이터는 sembast(IO 파일 / 웹 IndexedDB) 스토어 meta·card_states·review_logs(추가 전용)·daily_plans·badges; 테마는 기존 SharedPreferences
- Content IDs: 의미 `{lemma}:{key}`, 예문 `{senseId}:{sha1(en)[:10]}` — 배치에 의미 `key` 필수(일요일 생성 전 파이프라인 변경)
- Navigation: Landing(온보딩 여부만) → Onboarding | Root 탭(Home, Wordbook, Stats, Settings); 전체 화면 StudySession; WordDetail(lemma); Attribution; DebugTools는 develop·staging만; Authentication 라우트 유지·흐름 분리; events·event_detail·profile 제거; RootPage 세션 확인과 deepLinkBuilder 리다이렉트 제거
- Localization: 단일 로캘 ko(app_ko.arb 템플릿으로 전환)

### Files to Create
- core/learning/{study_day,answer_grader,fsrs_scheduler,daily_planner,queue_builder,example_picker,rewards}.dart
- core/tts/tts_service.dart (+ flutter/noop 구현)
- core/database/app_database.dart (+ _io/_web), core/database/learning_stores.dart
- common/data/entity/wordbook/*.dart, common/data/entity/learning/*.dart
- common/data/enum/{review_rating,question_kind,league_tier,badge_id,speech_rate}.dart
- common/usecase/wordbook/load_wordbook_use_case.dart
- common/usecase/learning/{submit_answer,ensure_daily_plan,settle_day,build_session,export_backup,import_backup,reset_learning,update_settings,complete_onboarding}_use_case.dart
- common/provider/{learning_settings,today_summary,gamification,tts}_provider.dart
- features/{onboarding,study_session,wordbook,word_detail,stats,settings,settings/attribution}/ (page, page_content, state, event)
- features/home/* 재작성, features/root/root_page.dart 탭 교체, features/landing/landing_page.dart 단순화

### New Packages Needed
- fsrs ^2.0.1 — FSRS 스케줄러(MIT, 순수 Dart, 웹 포함)
- sembast ^3.10.2, sembast_web ^2.4.7 — 로컬 DB(IO 파일, 웹 IndexedDB)
- flutter_tts ^4.2.5 — 예문 듣기(Linux 미지원 → Noop)
- file_picker — 백업 내보내기/가져오기
- uuid ^4.7.0 — 프로필·학습 로그 ID

## Tasks (from tasks breakdown)

### Task Count and Phases
13 tasks across 4 phases: Pipeline Prerequisite (1), Foundation (5), Core Implementation (5), Integration + Docs (2)

### Dependency Shape
Phase 0 (Task 0, pipeline) runs independently; Foundation tasks 1→2→{3‖4}→5 must all complete before Core tasks; Core tasks 6→{7‖8‖9‖10} run in parallel after Task 6 (navigation skeleton); Integration Tasks 11→12 require Tasks 7 and 10 respectively.
