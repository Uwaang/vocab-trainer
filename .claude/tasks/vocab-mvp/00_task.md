<vision>
## What are we building?
`tool/wordbook.py` 파이프라인에 안정적인 콘텐츠 ID 방식을 도입한다. 현재 순서 기반 ID(`bulk#1-1`)를 lemma + 의미 key + 문장 해시 방식으로 교체해, 데이터를 재생성해도 학습 기록이 엉키지 않도록 한다.

## Why are we building it?
일요일 대량 생성 전에 반드시 끝내야 한다. 지금 ID 방식을 유지한 채로 전체 NAWL 데이터를 생성하면 나중에 의미 순서가 바뀌었을 때 모든 학습 기록이 잘못된 의미에 연결된다.

## How does it connect to everything else?
`assets/data/wordbooks/nawl.json`의 의미 ID가 앱의 `CardStateEntity.senseId`와 `ReviewLogEntity.senseId`의 외래 키 역할을 한다. ID 체계가 확정되어야 엔티티 설계가 완성된다.

## What does success look like?
- `python3 tool/wordbook.py build` 성공, `nawl.json` 의미 ID가 `absorb:absorb-liquid`, 예문 ID가 `absorb:absorb-liquid:a3f9b12c10` 형태
- `python3 -m unittest discover -s tool -p 'test_*.py'` 전체 통과
- `docs/PROJECT_GUIDELINES.md` "Wordbook Data" 섹션이 새 형식을 반영
</vision>

<foundation>
## Data Model

### 변경 사항
- 배치 JSON 의미 객체에 `key` 필수 필드 추가 (영어 소문자 kebab-case, 1~3 단어, 같은 단어 안에서 유일)
- 의미 ID: `"{lemma}:{key}"` (예: `absorb:absorb-liquid`, `bulk:majority`)
- 예문 ID: `"{senseId}:{sha1(정규화 en)[:10]}"` (정규화 = 소문자 + 공백 압축)
- 빌드 출력의 의미 객체에 `id`, `key` 필드 모두 포함

### `pilot.json` 갱신
- 각 의미 객체에 `key` 필드 추가 (예: absorb의 두 의미 → `absorb-liquid`, `absorb-information`)
- 기존 예문은 그대로 유지하고 ID만 재계산

## Dependencies
### Requires
- 기존 `tool/wordbook.py`, `tool/test_wordbook.py`, `tool/wordbook/generated/nawl/pilot.json`

### Provides
- 갱신된 `tool/wordbook.py` (key 검증, 새 ID 생성)
- 갱신된 `tool/test_wordbook.py`
- 갱신된 `tool/wordbook/generated/nawl/pilot.json`
- 재생성된 `assets/data/wordbooks/nawl.json`
- 갱신된 `docs/PROJECT_GUIDELINES.md` "Wordbook Data" 섹션
</foundation>

<implementation>
## Core Behavior

### `tool/wordbook.py` 변경
1. `validate()` 함수에 `key` 검증 추가:
   - 존재 여부 필수 체크
   - 형식: `^[a-z][a-z0-9]*(-[a-z][a-z0-9]*){0,2}$`
   - 단어 안 유일성 확인
2. 의미 ID 생성: `f"{lemma}:{sense['key']}"`
3. 예문 ID 생성:
   ```python
   import hashlib
   def _example_id(sense_id: str, en: str) -> str:
       normalized = ' '.join(en.lower().split())
       h = hashlib.sha1(normalized.encode()).hexdigest()[:10]
       return f"{sense_id}:{h}"
   ```
4. 빌드 출력 의미 객체에 `"id"`, `"key"` 필드 추가

### `tool/test_wordbook.py` 변경
- 기존 `#N` / `#N-M` ID 테스트를 새 형식으로 교체
- `key` 없는 의미 → 오류 테스트 추가
- 중복 `key` → 오류 테스트 추가
- 예문 ID가 `{senseId}:{10자}` 형태인지 검증

### `pilot.json` 갱신
각 의미에 `key` 추가. 예시:
- absorb: `"absorb-liquid"`, `"absorb-information"`
- accumulate: `"accumulate"` (단일 의미)
- acute: `"severe"`, `"sharp"`
- adverse: `"adverse"` (단일 의미)
- allocate: `"allocate"` (단일 의미)
- arbitrary: `"arbitrary"` (단일 의미)
- assembly: `"assembly-gathering"`, `"assembly-construction"`
- authority: `"authority-power"`, `"authority-organization"`
- bulk: `"majority"`, `"large-quantity"`
- spectrum: `"light-spectrum"`, `"range"`

### `docs/PROJECT_GUIDELINES.md` 갱신
"Batch file format" 예시에 `"key"` 필드 추가:
```json
{
  "key": "majority",
  "ko": "대부분",
  "gloss": "the bulk of sth",
  "examples": [...]
}
```
"Writing senses" 하위 섹션에 `key` 규칙 설명 추가.

## Edge Cases
- 단일 의미 단어는 key를 lemma 자체로 쓰는 것을 허용 (예: `"accumulate"`)
- key에 hyphen이 없어도 됨 (1단어 OK)
</implementation>

<constraints>
## Must Have
- `python3 tool/wordbook.py build` 오류 없이 완료
- `python3 -m unittest discover -s tool -p 'test_*.py'` 통과
- `pilot.json` 모든 의미에 `key` 필드

## Must NOT Have
- 플러터 코드 변경 (이 태스크는 Python 파이프라인만)
- 새 Markdown 파일 생성

## Follow Existing Patterns From
- 기존 `tool/wordbook.py` 구조와 `validate()` 패턴 유지
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `python3 tool/wordbook.py check tool/wordbook/generated/nawl/pilot.json` 오류 0
- [ ] `python3 tool/wordbook.py build` 성공, `assets/data/wordbooks/nawl.json` 갱신
- [ ] `python3 -m unittest discover -s tool -p 'test_*.py'` 통과

## Ready to Ship
- [ ] 의미 ID 형식이 `{lemma}:{key}` 패턴
- [ ] 예문 ID 형식이 `{senseId}:{10진수 hex sha1}` 패턴
- [ ] `docs/PROJECT_GUIDELINES.md` Wordbook Data 섹션이 `key` 필드를 설명
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "선행 작업: 안정적인 콘텐츠 ID"
- `tool/wordbook.py`, `tool/test_wordbook.py`
- `tool/wordbook/generated/nawl/pilot.json`
- `docs/PROJECT_GUIDELINES.md` "Wordbook Data" 섹션

## Codebase Location
- Pipeline: `tool/wordbook.py`, `tool/test_wordbook.py`
- Batch data: `tool/wordbook/generated/nawl/`
- Asset: `assets/data/wordbooks/nawl.json`
- Docs: `docs/PROJECT_GUIDELINES.md`
</context>
