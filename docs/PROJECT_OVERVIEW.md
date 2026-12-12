# Vocab Trainer — Project Overview

This document reflects the current architecture. The app is a local-first English vocabulary trainer (NAWL academic words, Korean UI) built on a lean Flutter template derived from STRV.

## Stack and scope
- Flutter SDK pinned in `.fvmrc`; Android, iOS, Web JS/WASM, Linux, Windows and macOS compile targets.
- Material 3 with shared color and type themes, Flutter's native widgets and reusable example components.
- Riverpod with code generation, Freezed, AutoRoute, SharedPreferences for simple local UI state, and sembast (IndexedDB on Web) for learning records.
- Learning engine: FSRS scheduling (`fsrs`), optional text-to-speech (`flutter_tts`) and JSON backup files (`file_picker`). Everything works offline and without an account.
- Optional Supabase Auth using a public project URL and publishable key. Google/Apple use Supabase OAuth; native/desktop callbacks need independent real-device verification.
- No bundled REST API/backend, server database/CRUD, push/local notification service, threat detection, external analytics or store release pipeline. An opt-in tag workflow can publish a signed Android APK to GitHub Releases for Obtainium.

## Starting the app
Entry points `lib/main_develop.dart`, `lib/main_staging.dart`, and `lib/main_production.dart` call `setupApp`:
1. Initialize Flutter, choose flavor and load gitignored `.env` files.
2. Configure Supabase Auth if a URL/key pair is present. Otherwise use the mock-only demo.
3. Apply static-hosting Web routing when selected, desktop window defaults and theme/system-bar settings.
4. Construct `MaterialApp.router` using AutoRoute and the shared Material 3 theme.

Neither secret keys nor real Supabase credentials are injected by public CI. `tool/create_ci_env.dart` writes only empty placeholders for mock builds.

## Main screens and routes
- `LandingRoute`: loads the wordbook and learning settings, then opens onboarding on first launch or the tab shell.
- `OnboardingRoute`: picks the start band of the wordbook.
- `RootRoute`: adaptive tabs — Home (daily goal ring, streak, weekly league), Wordbook (band filter, search, learning status), Stats (14-day chart, accuracy, league history, badges) and Settings (study options, theme, backup/import/reset, attribution).
- `StudySessionRoute`: full-screen session — new-sense intro, blank-fill or meaning question, feedback with retype after a wrong answer, end-of-session retries and a summary.
- `WordDetailRoute` (`lemma`): senses, card state, recall probability and an example per sense.
- `AttributionRoute`: wordbook source and license (CC BY-SA 4.0) and open-source licenses.
- `AuthenticationRoute`: kept for future sign-in and sync; not reachable from the MVP flow.
- `DebugToolsRoute`: Material 3 component examples, linked from Settings in develop and staging only.

The Debug Tools page includes local widgets, dialogs, typography, theme colors and layout diagnostics. It does not request notification permissions or call remote placeholder endpoints.

## Repository map
- `lib/app/`: app initialization, platform setup, theme and routing.
- `lib/core/supabase/`: auth/client initialization and callback URL handling.
- `lib/core/database/`: SharedPreferences-backed local UI cache and the sembast learning store (`LearningStore`: profile, settings, card states, review logs, daily plans, gamification, badges).
- `lib/core/learning/`: pure learning logic — study day (04:00 boundary), answer grading, FSRS wrapper, daily plan and session queue, example rotation, word status and rewards.
- `lib/core/tts/`: text-to-speech service with a silent fallback.
- `lib/core/riverpod/`: event and async state helpers.
- `lib/common/`: reusable UI pieces, exceptions, extensions, entities, learning providers and use cases, auth use cases and validators.
- `lib/features/`: screens and their Riverpod state.
- `project_setup/`: app identity, icon and splash customizer.
- `tool/`: non-secret CI fixtures, native packaging helpers and the wordbook data pipeline (`wordbook.py`, sources and generated batches under `tool/wordbook/`).
- `assets/data/wordbooks/`: built vocabulary data shipped with the app; see [Wordbook Data](PROJECT_GUIDELINES.md#wordbook-data).
- `qa/` and `test/`: mock/runtime and unit/widget tests.
- `.github/workflows/`: quality, 7-target compile CI, JS/WASM runtime smoke and mock-only Pages previews.

## Working on the template
```sh
make install       # or install the pinned Flutter SDK yourself
make gen
make analyze
make test
make build-web
```

The canonical source is GitHub `main`, with PRs validated by GitHub Actions. Code-generated files are not a substitute for checking the source of truth in `lib/` and `pubspec.yaml`. Release artifacts from CI are compile-only and are not store-signed.

## Boundaries
Real Supabase OAuth E2E was validated for Google on a local Flutter Web QA build, not for every native platform. Public GitHub Pages remains mock-only; no real project keys or user credentials belong in public CI. Supabase Auth is not an application profile database.

Keep the original STRV license and attribution in `LICENSE` and `README.md`. Compatibility with obsolete STRV packages, APIs, Firebase tooling, notification scaffolds and distribution files is not a project goal.

For details, see [CI](CI.md), [QA](QA.md), [Supabase setup](SUPABASE_FIRST.md), and [Project setup](PROJECT_SETUP.md).
