<vision>
## What are we building?
`docs/PROJECT_OVERVIEW.md`의 화면·라우트 목록과 저장소 설명을 MVP 구조에 맞게 갱신하고, `README.md`의 기능 설명을 보카 트레이너 기능으로 갱신한다.

## Why are we building it?
코드와 함께 문서도 갱신하는 것이 `AGENTS.md` 규칙이다. 새 개발자나 AI 에이전트가 이 프로젝트를 처음 볼 때 `docs/`에서 올바른 그림을 얻어야 한다.

## How does it connect to everything else?
마지막 태스크. 모든 UI 작업(Task 6~11) 완료 후 실제 화면 목록과 일치하도록 갱신.

## What does success look like?
- `docs/PROJECT_OVERVIEW.md`의 화면 목록이 MVP 라우트와 일치
- `README.md`의 기능 설명이 보카 트레이너를 반영
- 새 Markdown 파일 생성 없음 (기존 파일만 수정)
</vision>

<foundation>
## Data Model
해당 없음.

## Dependencies
### Requires
- Task 6~11 완료 (실제 화면 목록 확정)
</foundation>

<implementation>
## Core Behavior

### `docs/PROJECT_OVERVIEW.md` 갱신
"Features and Screens" 또는 화면 목록 섹션을 아래로 교체:
```
Landing → Onboarding(첫 실행) 또는 Root(기존 사용자)
Root 탭:
  - 홈: 목표 링, 학습 시작, 연속 학습일, 리그
  - 단어북: 구간 필터, 검색, 미학습/학습 중/익힘 상태
  - 기록: 14일 그래프, 배지, 리그 이력
  - 설정: 학습 설정, 백업, 출처
StudySession: 전체 화면(fullscreenDialog) — intro→문항→결과→요약
WordDetail: 의미·카드 상태·예문 미리보기
Attribution: CC BY-SA NAWL 출처 + 라이선스 목록
DebugTools: develop·staging 플레이버만
Authentication: 등록됨, MVP 흐름에서는 미진입
```

저장소 설명 섹션:
- `lib/core/learning/`: 순수 Dart 학습 엔진 (추가)
- `lib/core/database/`: sembast DB (추가)
- `lib/core/tts/`: TTS 서비스 (추가)
- `lib/common/data/entity/wordbook/`, `learning/`: 콘텐츠·학습 엔티티 (추가)
- `assets/data/wordbooks/`: NAWL 단어북 자산 (이미 추가됨 — 확인)
- 삭제된 기능(events, event_detail, profile) 제거

### `README.md` 갱신
"Features" 또는 "Overview" 섹션:
```
## 주요 기능
- NAWL 학술 어휘 957단어 (CC BY-SA 4.0, Browne/Culligan/Phillips)
- 예문 빈칸 직접 입력 학습, 의미당 예문 6개 회전
- FSRS 기억 곡선 스케줄링, 목표 유지율 90%
- 로컬 우선, 오프라인, 로그인 불필요
- 연속 학습일, 보호권, 주간 리그, 배지 동기부여
- 학습 기록 JSON 내보내기/가져오기
- Android·Web 품질 보장
```

## Edge Cases
- 새 Markdown 파일 생성 금지 (`AGENTS.md` 규칙)
- 기존 섹션이 없으면 가장 적합한 위치에 추가
</implementation>

<constraints>
## Must Have
- 기존 파일만 수정, 새 파일 없음
- CC BY-SA 출처 명시

## Must NOT Have
- 새 `.md` 파일 생성
- 코드 변경

## Follow Existing Patterns From
- `docs/PROJECT_OVERVIEW.md` 기존 섹션 형식
- `README.md` 기존 테이블/목록 형식
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `docs/PROJECT_OVERVIEW.md` 화면 목록이 실제 라우트와 일치
- [ ] `README.md` 기능 설명이 보카 트레이너 반영
- [ ] 새 Markdown 파일 없음

## Ready to Ship
- [ ] 두 파일 갱신 완료
</quality_gates>

<context>
## Reference Materials
- `docs/PROJECT_OVERVIEW.md`
- `README.md`
- `AGENTS.md` "Documentation Ownership"

## Codebase Location
- `docs/PROJECT_OVERVIEW.md`
- `README.md`
</context>
