<vision>
## What are we building?
Flutter 프로젝트 설정을 보카 트레이너 MVP에 맞게 갱신한다. 새 패키지 추가, 자산 경로 등록, build.yaml 확인, 한국어 ARB 작성, 로캘 makefile 명령 갱신을 포함한다.

## Why are we building it?
이 태스크 없이는 이후 모든 태스크의 `import`와 코드 생성이 실패한다.

## How does it connect to everything else?
모든 태스크의 선제 조건이다. `pubspec.yaml` 패키지 버전이 확정되어야 엔티티, DB, 유스케이스 작업이 시작될 수 있다.

## What does success look like?
- `fvm flutter pub get` 오류 없이 완료
- `assets/localization/app_ko.arb` 작성 완료 (기존 영어 키 한국어 번역)
- `make gen` 로컬라이제이션 생성 성공 (`lib/assets/app_localizations.gen.dart`)
- `fvm flutter analyze` 로캘 관련 오류 없음
</vision>

<foundation>
## Data Model
해당 없음 (설정 파일 변경).

## Dependencies
### Requires
- 기존 `pubspec.yaml`, `build.yaml`, `makefile`, `assets/localization/app_en.arb`

### Provides
- 갱신된 `pubspec.yaml`
- 갱신된 `build.yaml` (필요 시)
- 한국어 로캘 `assets/localization/app_ko.arb`
- 갱신된 `makefile` localization 명령
- 갱신된 `lib/app/app.dart` (locale 지정 준비)

### Third-party integrations
- `fsrs: ^2.0.1`
- `sembast: ^3.10.2`
- `sembast_web: ^2.4.7`
- `flutter_tts: ^4.2.5`
- `file_picker: ^13.6.1` (최신 호환 버전 확인)
- `uuid: ^4.7.0`
- `path_provider` (이미 있을 가능성 높음, 없으면 추가)
</foundation>

<implementation>
## Core Behavior

### `pubspec.yaml`
`dependencies:` 섹션에 추가:
```yaml
  fsrs: ^2.0.1
  sembast: ^3.10.2
  sembast_web: ^2.4.7
  flutter_tts: ^4.2.5
  file_picker: ^13.6.1
  uuid: ^4.7.0
  path_provider: ^2.1.5   # 기존에 없으면 추가
```

`flutter.assets:` 섹션에 추가:
```yaml
    - assets/data/wordbooks/
```

### `build.yaml` 확인
`generate_for` 경로가 다음을 포함하는지 확인:
- `lib/common/data/entity/**` — Freezed 엔티티 (이미 있어야 함)
- `lib/features/**/*_state.dart` — 기능 상태
- `lib/features/**/*_event.dart` — 기능 이벤트
없으면 추가.

새로 추가되는 경로 중 codegen 대상이 되는 것:
- `lib/core/learning/` — Freezed 모델 없음(순수 Dart), riverpod 없음 → 추가 불필요
- `lib/core/database/` — riverpod provider 있음. 기존 `lib/core/database/shared_preferences.dart`가 이미 `generate_for`에 포함된 경우 패턴 확인

### `assets/localization/app_ko.arb`
`app_en.arb`의 모든 키를 한국어로 번역한 `app_ko.arb` 작성.
예:
```json
{
  "@@locale": "ko",
  "appTitle": "보카 트레이너",
  "@appTitle": { "description": "앱 이름" }
}
```
기존 영어 문자열을 한국어로 1:1 대응 번역. 메타 키(`@xxx`)는 description만 번역(선택).

### `makefile` localization 명령 갱신
```makefile
fvm flutter gen-l10n \
  --arb-dir assets/localization \
  --template-arb-file app_ko.arb \
  --output-localization-file app_localizations.gen.dart \
  --output-dir lib/assets
```
`app_en.arb` → `app_ko.arb`로 변경.

### `lib/app/app.dart`
`MaterialApp.router` 에 `locale: const Locale('ko')` 추가 준비. 기존 `localizationsDelegates` 설정이 있으면 `supportedLocales`에서 `en`을 `ko`로 교체.

## Edge Cases
- `file_picker` 버전 호환성: 최신 버전이 Dart 3.12 / Flutter 3.44를 지원하는지 `pubspec.yaml` 추가 후 `fvm flutter pub get` 결과로 확인
- `sembast_web`은 `web` platform을 위한 조건부 패키지라 `flutter pub get` 경고가 없어야 함
</implementation>

<constraints>
## Must Have
- `fvm flutter pub get` 오류 없이 완료
- `app_ko.arb` 기존 모든 ARB 키 포함
- `assets/data/wordbooks/` pubspec에 등록

## Must NOT Have
- 기존 Dart/Flutter 코드 직접 편집 (app.dart locale 추가는 준비 주석 또는 직접 적용 모두 가능)
- 생성 파일 직접 편집

## Follow Existing Patterns From
- `pubspec.yaml` 기존 의존성 형식
- `makefile` 기존 localization 타겟 형식
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `fvm flutter pub get` 성공
- [ ] `make gen` 성공 (로캘 파일 생성)
- [ ] `app_ko.arb` 에 기존 모든 키 존재

## Ready to Ship
- [ ] 패키지 6개 pubspec에 등록
- [ ] `assets/data/wordbooks/` 자산 경로 등록
- [ ] 한국어 ARB 완성
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — Integration Points, Localization
- `pubspec.yaml`, `build.yaml`, `makefile`
- `assets/localization/app_en.arb`

## Codebase Location
- `pubspec.yaml`
- `build.yaml`
- `makefile`
- `assets/localization/`
- `lib/app/app.dart`
</context>
