# Flutter Template Project Guidelines

These guidelines are intended to be safe defaults for contributors and AI assistants. They only document conventions that are visible in the current repository.

## Project Structure
- `lib/app`: app bootstrap, configuration, navigation, setup, and theme.
- `lib/common`: shared UI, data models, providers, use cases, extensions, and validation helpers.
- `lib/core`: Supabase Auth, local persistence, and Riverpod helpers.
- `lib/features`: feature folders, usually one folder per screen or flow.
- `lib/assets`: generated localization and asset accessors.

## Feature Layout
When a feature owns state, it commonly uses this file pattern:

```text
lib/features/<feature>/
  <feature>_page.dart
  <feature>_page_content.dart
  <feature>_state.dart
  <feature>_event.dart
```

Not every feature needs every file. Simple screens in the template only use `*_page.dart` and `*_page_content.dart`.

## Pages And UI
- Route widgets use `@RoutePage()`.
- Keep `*_page.dart` focused on route-level setup, event listeners, and scaffold structure.
- Put heavier widget trees in `*_page_content.dart`.
- Prefer shared widgets from `lib/common/component/` and `lib/common/composition/` before creating new primitives.
- For new UI use `Theme.of(context).colorScheme` and `Theme.of(context).textTheme`; existing `context.colorScheme` and `context.textTheme` getters read back from the active Material theme. Use `context.locale` for generated localization.
- `CustomAppBar` is a common default for top bars.
- `Scaffold` is used directly in the current template. Do not assume a `CustomScaffold` exists.
- Edge-to-edge behavior is coordinated through `CustomSystemBarsTheme` in `lib/app/theme/custom_system_bars_theme.dart`.
- Use `LayoutBuilder` when a widget must adapt to parent constraints, and use `MediaQuery.sizeOf(context)` only when the whole screen size matters. Prefer stable constraints (`Expanded`, `Flexible`, `ConstrainedBox`, grid delegates, or aspect ratios) over fixed dimensions that can overflow with localized text or narrow viewports.

## Material 3 Design System
- Flutter's **Material 3** is the default design foundation; do not add a second widget/theme framework without an explicit use case.
- `AppTheme.getThemeData` in `lib/app/theme/app_theme.dart` owns both light/dark `ColorScheme` and `TextTheme`, plus shared Material component themes. New screens should prefer `Theme.of(context).colorScheme` and `Theme.of(context).textTheme`.
- The palette is set role by role (not `ColorScheme.fromSeed`, which mutes and tints every role): indigo `primary` for learning actions, amber `tertiary` for streak/XP/rewards, slate neutrals with `surface` as the page background and `surfaceContainerLowest` (white) for cards, and `AppSemanticColors.success` (green) for the correct-answer highlight. Keep primary to roughly a tenth of a screen (buttons, blanks, progress); cards use `AppTheme.cardRadius`, controls `AppTheme.controlRadius`.
- Existing `CustomColorScheme` and `CustomTextTheme` are compatibility getters, backed by the current `ThemeData` at runtime. Their initial palette/type styles build the Material theme once. Additional semantic feedback colors live in `AppSemanticColors` (`ThemeExtension`); do not create a second runtime theme from brightness.
- Typography uses the platform sans-serif from Material 3 typography for every text role; no display font is bundled, so Latin and Hangul headings share one family. A derived app that needs a brand font should declare it under `flutter: fonts:` in `pubspec.yaml`, run `make gen`, and set `fontFamily` in `CustomTextTheme` (`lib/app/theme/custom_text_theme.dart`); prefer a font that covers the app's languages (for Korean, one with Hangul glyphs).
- Avoid speculative spacing/radius tokens. Introduce shared design tokens only after a genuinely repeated use arises; reserve `ThemeExtension` for colors or values that cannot be expressed by standard Material 3 properties.
- Regular `ElevatedButton` instances keep Material 3 defaults. `CustomButtonPrimary` retains useful loading, disabled and haptic behavior; it does not force a custom appearance on every Material button.
- The screens are real learning features backed by the local learning store. Show only figures computed from actual records; do not add pretend statistics or sample data to fill a screen.
- The existing responsive NavigationBar/NavigationRail shell is managed in RootPage; do not duplicate its breakpoint logic inside demo content. Figma/Widgetbook automation remains opt-in.
- For new features prefer built-in Material 3 widgets; create shared wrappers for actual repeated behavior, not solely to rename existing Flutter widgets.
- The debug UI examples use Flutter's `SwitchListTile`, `RadioGroup` / `RadioListTile`, and standard `showDatePicker` / `showTimePicker` APIs directly. Do not restore style-only wrappers for these stock controls.

## Shared UI: Components vs Compositions
- Use `lib/common/component/` for smaller reusable building blocks such as buttons, app bars, inputs, tabs, avatars, and low-level display widgets.
- Use `lib/common/composition/` for larger assembled UI blocks such as dialogs, placeholders, scroll containers, or responsive wrappers.
- Prefer extending an existing shared widget before creating a new feature-local abstraction with overlapping behavior.
- Keep shared UI widgets presentation-focused. Push IO, navigation, and state mutations back into feature notifiers, event listeners, or use cases.

## State Management
- Riverpod is the default state-management approach.
- Feature state is typically modeled with `freezed` classes ending in `State`.
- Stateful feature providers commonly use `@riverpod` classes ending in `StateNotifier`.
- Shared notifier helpers live in `lib/core/riverpod/state_handler.dart`.
- `AsyncValueExtension.mapState` and `mapContentState` from `lib/common/extension/async_value.dart` are the standard loading, error, and empty-state helpers.
- Prefer Dart pattern matching and sealed/freezed exhaustiveness when handling union states, events, and small branching models. Keep branches explicit when missing a case would change user-visible behavior.
- Keep `@Riverpod(keepAlive: true)` for app-scoped state or long-lived services, not one-shot command providers.
- For async use-case providers, prefer reading dependencies before the first `await` and continuing with captured objects instead of calling `ref` again later.
- If an auto-dispose use-case truly must access `ref` after an async gap, keep it alive only for that operation with `final link = ref.keepAlive(); try { ... } finally { link.close(); }`.
- If a page-scoped notifier resumes after `await`, guard UI-only follow-up work with `ref.mounted` before reading other providers or updating local state.

## One-Off Events
- One-off UI events use `EventNotifier<T>` from `lib/core/riverpod/event_notifier.dart`.
- Event payloads are often modeled as `freezed` unions in `*_event.dart`.
- Listen to event providers in the page widget and keep side effects such as navigation and snackbars there.

## Navigation
- AutoRoute is configured in `lib/app/navigation/app_router.dart`.
- Use generated route classes through `context.router`.
- The main shell is `RootRoute`, which hosts tab routes for Home, Wordbook, Stats and Settings.
- `RootPage` uses an `AutoTabsRouter` shell with Material 3 `NavigationBar` below 600 logical pixels and `NavigationRail` at 600 pixels or wider (including resized desktop/web windows). The tab page stays inside the same `AutoTabsRouter`; only navigation chrome changes with the available width.
- `tabsRouter.activeIndex` / `tabsRouter.setActiveIndex` remain the **only source of tab selection state** for both layouts. Avoid separate rail selection state or platform-specific branching. The wide layout keeps tab content in the remaining width next to the rail.
- Other top-level routes are Landing, Onboarding, Study Session (full-screen dialog), Word Detail, Attribution, Debug Tools and the dormant Authentication route.

## Data And Networking
- The base template has **no default application REST API or Dio client**. Supabase Auth handles identity only.
- If your app needs a backend, select the client and model layer for that concrete service; keep transport DTOs separate from UI entities.
- Keep app-facing models in `lib/common/data/entity/` when useful.
- When parsing backend variants, nullable fields, or enum-like strings, use explicit Dart pattern matching or guarded branches so unknown values are intentional rather than accidental.
- Keep IO-oriented logic in Riverpod use cases under `lib/common/usecase/`.
- Use `Flogger` when extra diagnostics are useful in service or integration code.

## Auth and local storage
- The only configured default backend is **Supabase Auth**, via `lib/core/supabase/supabase_service.dart`. When URL/key are both absent, first-screen demo uses mock sign-in; a mock user is not a Supabase session.
- Authorization tokens come from the authenticated Supabase session via `getAuthorizationTokenUseCase`. Google/Apple provider callbacks require external configuration and are not verified on all target devices.
- SCRUM-437 expressly excludes creating database tables, migrations, application CRUD, Supabase Storage or Edge Functions. `getDatabaseUserUseCase` / `setDatabaseUserUseCase` refer to the existing **local SharedPreferences** cache, not a Supabase application table.
- Learning records live in the local sembast database behind `LearningStore` (`lib/core/database/learning_store.dart`; IndexedDB on Web). Widgets and notifiers reach it only through providers and use cases. The database is opened once by the keep-alive `learningStoreProvider`.
- Learning progress is keyed by the sense id `<lemma>:<key>` (see [Wordbook Data](#wordbook-data)), and every review log carries the local profile id. Keep both stable: they are what a later account sync would upload and merge.
- Learning use cases take `LearningDeps.of(ref)` before their first `await` and pass it to plain functions (`submitAnswer`, `settleDay`, `buildStudyQueue`, `loadStudySnapshot`), which page notifiers may call directly. Inject time through `clockProvider` and randomness through `randomProvider` so tests stay deterministic.
- The study day starts at 04:00 local time (`StudyDay`). Change schedule, XP, streak, league or badge thresholds only in `PlanRules` and `RewardRules`, and update the PRD-backed tests with them.

## Local Storage
- SharedPreferences access is centralized in `lib/core/database/shared_preferences.dart`.
- User persistence flows through `getDatabaseUserUseCase` and `setDatabaseUserUseCase`.
- `CurrentUserState` is the app-level cached user provider.

## Localization And Assets
- Localization is generated into `lib/assets/`.
- Add strings to the ARB files under `assets/localization/`.
- The app is Korean only: `assets/localization/app_ko.arb` is the template and only ARB file.
- Use generated localization through `context.locale`.
- Use generated asset accessors from `Assets.*` instead of raw asset paths whenever possible.
- Run `make gen` after changing localization inputs or asset declarations.

## Wordbook Data
Vocabulary data ships as a built JSON asset. Its sources, format and writing rules are defined here.

### Sources and license
- **NAWL** (New Academic Word List 1.2, about 960 words of general academic English) supplies the word list, frequency rank, band (1-19) and word forms. It is licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) by Browne, C., Culligan, B., and Phillips, J. ([official page](https://www.newgeneralservicelist.com/new-academic-word-list)). The unmodified files are kept in `tool/wordbook/sources/nawl/`.
- Senses, Korean meanings, example sentences and translations are original writing for this project, released under the same CC BY-SA 4.0 license because the asset combines them with NAWL data. The built asset carries the attribution in its `attribution` field, and the app must show it (for example on an about or licenses screen).
- Never copy definitions, example sentences or translations from dictionaries, commercial wordbooks or textbooks.
- NAWL deliberately excludes the 2,800 core words of the New General Service List (NGSL), so common TOEFL words such as *yield* or *phase* are not in it. NGSL words are a later wordbook.

### Layout
- `tool/wordbook/sources/nawl/`: unmodified NAWL files (`NAWL_12_stats.csv` for rank and band, `NAWL_12_lemmatized_for_teaching.csv` for word forms).
- `tool/wordbook/generated/nawl/*.json`: written batch files in the format below; a word appears in exactly one batch. `pilot.json` is the reference for tone and quality.
- `tool/wordbook.py`: `plan`, `check` and `build` commands; tests in `tool/test_wordbook.py`.
- `assets/data/wordbooks/nawl.json`: built app asset. Generated by `build`; do not edit by hand.

### Batch file format
A batch file is a JSON array of word entries:

```json
[
  {
    "lemma": "bulk",
    "pos": "noun",
    "senses": [
      {
        "key": "majority",
        "ko": "(the bulk of) 대부분",
        "gloss": "the main or largest part of something",
        "examples": [
          {"en": "The bulk of the evidence supports the theory.", "answer": "bulk",
           "ko": "증거의 대부분이 그 이론을 뒷받침한다.", "ko_hl": "대부분"}
        ]
      }
    ]
  },
  {"lemma": "sin", "skip": "Abbreviation of sine; not useful as a vocabulary item"}
]
```

- `lemma`: the NAWL headword exactly as in the source list. `pos`: `noun`, `verb`, `adjective`, `adverb`, `preposition` or `conjunction`.
- `skip`: instead of `pos` and `senses`, a reason for leaving the word out of the wordbook.
- `senses[].key`: 1 to 3 lowercase English words joined by `-` (`majority`, `large-quantity`), unique within the word. It names the sense permanently: the app stores learning progress under the sense id `<lemma>:<key>`, so never rename or reuse a key once it is committed.
- `senses[].ko`: short Korean meaning; `senses[].gloss`: short English definition in your own words.
- `examples[].answer`: the exact form of the word as it appears in `en`, case included. It becomes the blank.
- `examples[].ko_hl`: the exact substring of `ko` that translates the blank; the app highlights it.
- `build` adds `rank`, `band`, `forms`, the sense id (`bulk:majority`), example ids (`bulk:majority:<first 10 hex digits of the SHA-1 of the sentence, lowercased with spaces collapsed>`) and character offsets for the blank and the highlight. Ids do not depend on order, so senses and examples can be reordered, and editing a sentence only gives that sentence a new id.

### Writing senses
1. Give each word **1 to 3 senses**, most important first. Include only senses a learner meets in academic reading and lectures (TOEFL level); leave out rare, archaic, slang and highly technical senses.
2. A sense is a separate **meaning**. Split senses when the Korean meaning differs (bulk: "대부분" vs "(in bulk) 대량"); do not split grammatical variations of one meaning.
3. Every example of a sense must use the word **in that sense only**. If a sentence could be read in another listed sense, rewrite it.
4. `ko` is concise: two or three Korean equivalents separated by commas, with a parenthetical context marker when it helps, for example `(감각·지각이) 예민한, 날카로운`.
5. Skip a word (with a reason) only when it has no learnable meaning as an English vocabulary item, such as an abbreviation or symbol, not because it is technical.

### Writing example sentences
1. Exactly **6 examples per sense**, 8 to 20 words each, natural modern English at the difficulty of TOEFL reading passages and lectures.
2. Vary topics (natural science, social science, history, arts, campus life, everyday life) and sentence structures; no two examples of a sense share a topic or pattern.
3. Mix word forms where natural (absorb / absorbed / absorbing). `answer` must be a form of the lemma and appear **exactly once** in the sentence as a whole word.
4. The context, together with the Korean translation, must make the meaning inferable; avoid sentences where many other words fit the blank equally well.
5. Statements are true or plainly hypothetical. No real living people, brands, politics or other sensitive topics. Never reuse a sentence from another sense or word.

### Writing Korean translations
1. Natural written Korean in plain style (해라체: ~다), not a word-for-word gloss.
2. `ko_hl` is the shortest span that carries the target word's meaning and appears **exactly once** in `ko`; rephrase the translation if the span would repeat.
3. When English uses a fixed phrase (the bulk of, in bulk), highlight the Korean that carries the target word's meaning (대부분, 대량으로).

### Pipeline
- `python3 tool/wordbook.py plan` lists the words without a batch file, in rank order, 40 per batch (`r<first rank>` ids).
- Write each batch to `tool/wordbook/generated/nawl/<id>.json`, then run `python3 tool/wordbook.py check <file>` and fix every `ERROR`; review `WARN` lines (usually an irregular form missing from the NAWL list).
- Before committing a batch, a second reviewer (not its writer) confirms that every example uses the stated sense and that the translation and highlight read naturally.
- `python3 tool/wordbook.py build` validates all batches and rewrites the asset; commit the batch files together with the rebuilt asset.
- While later bands are still being written, `build --max-band N` ships only bands 1–N (every batch is still validated). The current asset is built with `--max-band 10`; band 10 is partial until its remaining batches are written.

## Code Generation
- The repo uses `freezed`, `json_serializable`, `riverpod_generator`, `auto_route_generator`, and FlutterGen.
- Generation rules are defined in `build.yaml`.
- DTO codegen currently expects `*_dto.dart` naming in `lib/common/data/dto/`.
- Generated files are tool-owned and should not be edited manually.
- After changing annotations, routes, DTOs, localization, or assets, run `make gen`.

## FVM And Commands
- Flutter is managed with FVM. The pinned version lives in `.fvmrc`.
- Prefer `fvm flutter ...` and `fvm dart ...` commands over machine-global Flutter commands.
- If a non-interactive shell cannot find `fvm`, check `$HOME/.pub-cache/bin/fvm`; repo-local skill scripts use that fallback when available.
- Common commands:
  - `make gen`
  - `make watch`
  - `fvm flutter analyze`
  - `fvm flutter test`

For icon/splash generation, app renaming or keystore handling, follow `docs/PROJECT_SETUP.md` instead of scattered tool-local READMEs.

## AI Workflow Tooling
- Repo-local skills live under `.agents/skills/` and Claude Code symlinks live under `.claude/skills/`.
- Skill scripts should be executable and syntax-check clean before relying on them:
  - `bash -n .agents/skills/build-verify/scripts/verify.sh`
  - `bash -n .agents/skills/lint-format/scripts/lint-format.sh`
  - `sh -n .agents/skills/release-builds/scripts/archive_ios_ipa.sh`
- PR-related skills use GitHub CLI. Install it locally and authenticate with `gh auth login`; verify with `gh auth status`.
- If `gh auth status` reports an invalid `GITHUB_TOKEN` or `GH_TOKEN`, clear or replace that environment variable so the stored GitHub CLI login can be used.

## Flutter And Package Upgrades
- Treat `.fvmrc` and `pubspec.yaml` as the source of truth for SDK and package versions.
- When upgrading Flutter, align the Flutter version in `pubspec.yaml` with `.fvmrc`.
- After SDK or dependency upgrades, run `fvm flutter pub get`, `make gen`, `fvm flutter analyze`, and `fvm flutter test`.
- Resolve package conflicts from the smallest incompatible dependency chain first. Prefer updating direct constraints in `pubspec.yaml`, keep generator/runtime annotation pairs aligned, and let `pub` regenerate `pubspec.lock` instead of editing it by hand.
- Re-check generator compatibility when touching versioned pairs such as:
  - `freezed` and `freezed_annotation`
  - `json_serializable` and `json_annotation`
  - `riverpod_generator` and `riverpod_annotation`
  - `auto_route_generator` and `auto_route`
- For larger upgrades, inspect native platform files and startup integrations, especially Supabase authentication, iOS pods, Android Gradle config, and generated code.

## Testing
- Widget tests live under `test/`.
- Patrol-based integration tests live under `integration_test/`.
- Patrol CLI is configured through `pubspec.yaml` with `patrol.test_directory: integration_test`.
- `make integration_test` runs `patrol test --flavor develop`.
- For Android integration tests, ensure `adb` is already available on your shell `PATH`.
- Add or update tests when the task calls for behavior changes, bug fixes, or new features. Do not assume tests are off-limits.
- Prefer focused widget tests for shared UI, provider-driven visual states, and user-visible bug fixes. Call `Configuration.setup(flavor: Flavor.develop)` before tests that may read `Configuration.instance`, wrap provider-dependent widgets in `ProviderScope`, override IO-facing providers, include generated localization delegates when using `context.locale`, and avoid real network, Supabase Auth user creation, storage, or platform side effects in widget tests.

## Release And Versioning Notes
- The repo contains release-oriented files and commands such as `release_notes.txt`, Android app bundle generation, and iOS IPA generation.
- Keep release notes and version bumps consistent with the actual release task rather than changing them opportunistically during unrelated work.
- Treat branching, tagging, and publishing flow as team policy. GitHub `main` is the canonical public repository; the PR/CI policy is documented in `docs/CI.md`. Confirm release targets before changing branches, tags or distribution.
- For build validation use the current GitHub Actions compile matrix or `make build-web`. Signed Android APKs are published only by the opt-in tag workflow described in `docs/CI.md`; other signed release tasks require separate design and private configuration.

## Adding A New Screen
1. Create a new folder under `lib/features/<feature>/`.
2. Add a `*_page.dart` route widget and a `*_page_content.dart` widget.
3. If the screen has async state or actions, add `*_state.dart` and optionally `*_event.dart`.
4. Register the route in `lib/app/navigation/app_router.dart`.
5. Use shared widgets, theme extensions, localization, and existing use-case patterns instead of wiring services directly in the UI.
6. Run `make gen` if the work changed routes, annotations, localization, DTOs, or assets.

## Template Caveats
- Some historical agent skills may still describe Firebase, freeRASP or secret tooling that was removed from the base template. They are not supported runtime features; do not restore them by following outdated instructions.
- Read `lib/app/setup/setup_app.dart` before treating a service as production-ready.
- Prefer documenting newly discovered, stable conventions here instead of scattering AI instructions across multiple files.
