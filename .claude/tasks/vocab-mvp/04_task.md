<vision>
## What are we building?
sembast 기반 로컬 DB 레이어와 단어북 자산 로더를 작성한다. `lib/core/database/`에 플랫폼별 Factory 조건부 임포트와 스토어 정의, `lib/common/usecase/wordbook/load_wordbook_use_case.dart`에 `rootBundle` 로드·파싱·색인 생성을 구현한다.

## Why are we building it?
Task 5 유스케이스들이 DB 스토어와 단어북을 직접 사용한다. 먼저 확정되어야 한다.

## How does it connect to everything else?
- DB: 모든 학습 유스케이스(Task 5)의 IO 창구
- 단어북 로더: `wordbookProvider`(keepAlive)를 통해 큐 빌더, 단어북 화면(Task 9), 세션(Task 7) 모두 사용

## What does success look like?
- `fvm flutter test test/core/database/` 메모리 DB 테스트 통과
- `fvm flutter analyze` 오류 없음
- 단어북 로더가 `nawl.json` pilot 자산을 올바르게 파싱
</vision>

<foundation>
## Data Model
Task 2의 모든 엔티티 타입 사용.

### sembast 스토어 정의 (`learning_stores.dart`)
```dart
// meta store: profile, settings, gamification
final metaStore = StoreRef<String, Map<String, dynamic>>.main();

// card_states store
final cardStatesStore = StoreRef<String, Map<String, dynamic>>('card_states');

// review_logs store
final reviewLogsStore = StoreRef<String, Map<String, dynamic>>('review_logs');

// daily_plans store
final dailyPlansStore = StoreRef<String, Map<String, dynamic>>('daily_plans');

// badges store
final badgesStore = StoreRef<String, Map<String, dynamic>>('badges');
```

## Dependencies
### Requires
- Task 1 (`sembast`, `sembast_web`, `path_provider` pubspec에 추가)
- Task 2 (엔티티 타입)

### Provides
- `lib/core/database/app_database.dart` — `appDatabaseProvider`(keepAlive)
- `lib/core/database/app_database_io.dart` — IO factory
- `lib/core/database/app_database_web.dart` — web factory
- `lib/core/database/learning_stores.dart` — 스토어 레퍼런스
- `lib/common/usecase/wordbook/load_wordbook_use_case.dart` — `wordbookProvider`(keepAlive)
</foundation>

<implementation>
## Core Behavior

### `app_database.dart`
```dart
// 조건부 임포트 패턴
import 'app_database_io.dart'
    if (dart.library.html) 'app_database_web.dart' as factory_impl;

@Riverpod(keepAlive: true)
Future<Database> appDatabase(Ref ref) async {
  return factory_impl.openDatabase();
}
```

### `app_database_io.dart`
```dart
Future<Database> openDatabase() async {
  final dir = await getApplicationSupportDirectory();
  return databaseFactoryIo.openDatabase(
    path.join(dir.path, 'vocab.db'),
    version: 1,
    onVersionChanged: (db, oldVer, newVer) async {
      // 현재 버전 1: 마이그레이션 없음
    },
  );
}
```

### `app_database_web.dart`
```dart
Future<Database> openDatabase() async {
  return databaseFactoryWeb.openDatabase('vocab.db');
}
```

### `load_wordbook_use_case.dart`
```dart
@Riverpod(keepAlive: true)
Future<WordbookEntity> wordbook(Ref ref) async {
  final jsonStr = await rootBundle.loadString(Assets.data.wordbooks.nawl);
  final map = await compute(jsonDecode, jsonStr) as Map<String, dynamic>;
  // JSON 구조: { id, title, attribution, license, words: [...] }
  // words의 각 sense에 lemma 필드 주입 (빌드 출력에 없으면 word.lemma에서 가져옴)
  final wb = WordbookEntity.fromJson(map);
  return wb; // getter로 색인 접근 가능
}
```

### `test/core/database/app_database_test.dart`
```dart
// databaseFactoryMemory 사용
test('card state round-trip', () async {
  final db = await databaseFactoryMemory.openDatabase(inMemoryDatabasePath);
  // CardStateEntity → toJson → sembast 저장 → 불러오기 → fromJson → 비교
});
```

## Edge Cases
- 웹에서 `compute(jsonDecode, ...)` → 웹은 isolate 없음, `jsonDecode`를 직접 호출. `kIsWeb`으로 분기 또는 `compute` fallback 허용.
- `WordbookEntity.fromJson` 시 `SenseEntity.lemma`가 JSON에 없으면: 빌드 출력에 `lemma` 주입이 안 되어 있으면 로더에서 주입.
- sembast `StoreRef`는 싱글턴 패턴 — 앱 전체에서 같은 레퍼런스 사용.
</implementation>

<constraints>
## Must Have
- 조건부 임포트로 IO/웹 분기
- `wordbookProvider` keepAlive
- `appDatabaseProvider` keepAlive
- 테스트는 `databaseFactoryMemory` 사용 (실 파일 없음)

## Must NOT Have
- sembast 스토어를 위젯에서 직접 접근
- 생성 파일 직접 편집

## Follow Existing Patterns From
- `lib/core/database/shared_preferences.dart` provider 패턴 (keepAlive)
- `lib/common/provider/theme_mode_provider.dart` keepAlive 패턴
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `fvm flutter test test/core/database/` 통과
- [ ] `fvm flutter analyze` 오류 없음
- [ ] `wordbookProvider`가 `nawl.json` pilot 파싱 성공 (parse test)
- [ ] `make gen` 성공

## Ready to Ship
- [ ] DB 열기 IO/웹 분기 완성
- [ ] 5개 스토어 정의 완성
- [ ] 단어북 로더 완성
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "영속화", "Integration Points" sembast
- sembast pub.dev 문서
- `lib/core/database/shared_preferences.dart`

## Codebase Location
- `lib/core/database/`
- `lib/common/usecase/wordbook/`
- `test/core/database/`
</context>
