<vision>
## What are we building?
앱의 내비게이션 골격을 보카 트레이너 MVP에 맞게 재구성한다. Landing 단순화(온보딩 여부만 판단), OnboardingRoute 신규 추가, Root 탭 4개(홈/단어북/기록/설정), 템플릿 예제 기능 제거, 인증 흐름 분리, 한국어 단일 로캘 전환, `make gen` 실행.

## Why are we building it?
Task 7~10의 UI 작업이 올바른 라우트 아래 붙으려면 골격이 먼저 완성되어야 한다.

## How does it connect to everything else?
- 모든 기능 화면이 이 라우트 아래에 붙는다
- `LandingPage`가 `learningSettingsProvider`의 `onboarded` 플래그로 분기한다 (Task 5 의존)
- 한국어 로캘 전환 시 기존 위젯 테스트 영어 문자열을 함께 고쳐야 한다

## What does success look like?
- `make gen` 성공 (`app_router.gr.dart` 갱신)
- `fvm flutter analyze` 오류 없음
- 앱 시작 시 Landing → Onboarding(첫 실행) 또는 Root(기존 사용자) 흐름
- Root에 탭 4개(홈/단어북/기록/설정) 표시
</vision>

<foundation>
## Data Model
새로운 라우트 클래스들:
- `OnboardingRoute` → `lib/features/onboarding/onboarding_page.dart` (`@RoutePage`)
- `HomeRoute`, `WordbookRoute`, `StatsRoute`, `SettingsRoute` → 각 `@RoutePage`
- `StudySessionRoute` (fullscreenDialog) → Task 7에서 구현
- `WordDetailRoute` → Task 9에서 구현
- `AttributionRoute` → Task 10에서 구현

## Dependencies
### Requires
- Task 5 완료 (`learningSettingsProvider`)
- Task 1 완료 (`app_ko.arb`)

### Provides
- 갱신된 `lib/app/navigation/app_router.dart`
- 갱신된 `lib/features/root/root_page.dart`
- 갱신된 `lib/features/landing/landing_page.dart`
- 신규 `lib/features/onboarding/` (스켈레톤)
- 신규 `lib/features/home/`, `lib/features/wordbook/`, `lib/features/stats/`, `lib/features/settings/` (스켈레톤)
- 갱신된 `lib/app/app.dart` (`locale`, deepLinkBuilder 제거)
- 삭제: `lib/features/events/`, `lib/features/event_detail/`, `lib/features/profile/`
</foundation>

<implementation>
## Core Behavior

### `lib/app/navigation/app_router.dart` 갱신
```dart
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: LandingRoute.page, initial: true),
    AutoRoute(page: OnboardingRoute.page),
    AutoRoute(
      page: RootRoute.page,
      children: [
        AutoRoute(page: HomeRoute.page, initial: true),
        AutoRoute(page: WordbookRoute.page),
        AutoRoute(page: StatsRoute.page),
        AutoRoute(page: SettingsRoute.page),
      ],
    ),
    AutoRoute(page: StudySessionRoute.page, fullscreenDialog: true),
    AutoRoute(page: WordDetailRoute.page),
    AutoRoute(page: AttributionRoute.page),
    AutoRoute(page: DebugToolsRoute.page),
    AutoRoute(page: AuthenticationRoute.page),  // 흐름 분리, 라우트는 유지
  ];
}
```

### `lib/features/landing/landing_page.dart` 단순화
```dart
@RoutePage()
class LandingPage extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(learningSettingsProvider);
    return settings.when(
      data: (s) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (s.onboarded) context.router.replace(const RootRoute());
          else context.router.replace(const OnboardingRoute());
        });
        return const SizedBox.shrink();
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text(e.toString()))),
    );
  }
}
```
Supabase 세션 확인 로직 제거.

### `lib/app/app.dart` 갱신
- `deepLinkBuilder`의 `/root-route` 리다이렉트 제거
- `locale: const Locale('ko')` 추가
- `supportedLocales`에서 `en` 제거 또는 `ko`만 남김

### `lib/features/root/root_page.dart` 갱신
- Supabase 세션 확인 로직 제거
- 탭 4개: 홈(아이콘: home), 단어북(book), 기록(bar_chart), 설정(settings)
- `NavigationDestination` 레이블은 ARB에서 가져온다
- 기존 NavigationRail 로직(600 이상) 유지

### 스켈레톤 페이지 생성
각 `@RoutePage` 클래스에 최소 플레이스홀더:
```dart
@RoutePage()
class OnboardingPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('온보딩')));
}
```
마찬가지로 HomeRoute, WordbookRoute, StatsRoute, SettingsRoute, StudySessionRoute, WordDetailRoute, AttributionRoute 스켈레톤 작성. 이후 Task 7~10에서 채움.

### 삭제 대상
- `lib/features/events/`
- `lib/features/event_detail/`
- `lib/features/profile/`
- 관련 테스트: `test/features/events/` (있으면)

기존 `test/features/home/`과 `test/features/authentication/` 위젯 테스트가 영어 로캘 문자열을 참조하면 한국어 ARB 키로 갱신.

### `make gen` 실행

## Edge Cases
- `StudySessionRoute`는 fullscreenDialog이므로 탭 내비게이션과 다른 스택. AutoRoute `fullscreenDialog: true` 설정.
- `AuthenticationRoute` 라우트는 유지하되 Landing에서 진입하지 않음.
- 기존 위젯 테스트가 `app_en.arb` 문자열에 의존하면 `app_ko.arb`로 갱신.
</implementation>

<constraints>
## Must Have
- 탭 4개 Root 완성
- Landing 온보딩 분기
- Supabase 세션 확인 / deepLink 리다이렉트 제거
- `make gen` 성공

## Must NOT Have
- 생성 파일 직접 편집 (`*.gr.dart`, `*.g.dart`)
- events/event_detail/profile 코드 유지

## Follow Existing Patterns From
- 기존 `lib/app/navigation/app_router.dart` 구조
- `lib/features/root/root_page.dart` NavigationRail + NavigationBar 패턴
- `lib/features/landing/landing_page.dart` 현재 구조
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `make gen` 성공 (app_router.gr.dart 갱신)
- [ ] `fvm flutter analyze` 오류 없음
- [ ] 기존 위젯 테스트 통과 (한국어 ARB 적응 포함)

## Ready to Ship
- [ ] Root 탭 4개 작동
- [ ] Landing → Onboarding / Root 분기
- [ ] 삭제 기능 없음 확인 (events, event_detail, profile)
- [ ] 한국어 로캘 전환 완료
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "화면과 라우트"
- `lib/app/navigation/app_router.dart`
- `lib/features/landing/landing_page.dart`
- `lib/features/root/root_page.dart`
- `lib/app/app.dart`

## Codebase Location
- `lib/app/navigation/app_router.dart`
- `lib/app/app.dart`
- `lib/features/landing/`
- `lib/features/root/`
- 삭제: `lib/features/events/`, `lib/features/event_detail/`, `lib/features/profile/`
</context>
