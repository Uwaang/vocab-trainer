import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/features/authentication/authentication_page.dart';
import 'package:flutter_app/features/debug_tools/debug_tools_page.dart';
import 'package:flutter_app/features/home/home_page.dart';
import 'package:flutter_app/features/landing/landing_page.dart';
import 'package:flutter_app/features/onboarding/onboarding_page.dart';
import 'package:flutter_app/features/root/root_page.dart';
import 'package:flutter_app/features/settings/attribution/attribution_page.dart';
import 'package:flutter_app/features/settings/settings_page.dart';
import 'package:flutter_app/features/stats/stats_page.dart';
import 'package:flutter_app/features/study_session/study_session_page.dart';
import 'package:flutter_app/features/word_detail/word_detail_page.dart';
import 'package:flutter_app/features/wordbook/wordbook_page.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';
part 'app_router.gr.dart';

@riverpod
AppRouter appRouter(Ref ref) => AppRouter();

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => const RouteType.adaptive();

  @override
  List<AutoRoute> get routes => [
    // Subtitle: Landing Route
    CustomRoute<void>(
      page: LandingRoute.page,
      initial: true,
      // We don't really need to animate landing page, because
      // it doesn't have UI, it's covered by splash screen.
      duration: Duration.zero,
    ),
    AutoRoute(page: OnboardingRoute.page),

    // Subtitle: Main Routes
    AutoRoute(
      page: RootRoute.page,
      children: [
        AutoRoute(page: HomeRoute.page),
        AutoRoute(page: WordbookRoute.page),
        AutoRoute(page: StatsRoute.page),
        AutoRoute(page: SettingsRoute.page),
      ],
    ),
    AutoRoute(page: StudySessionRoute.page, fullscreenDialog: true),
    AutoRoute(page: WordDetailRoute.page, path: '/word/:lemma'),
    AutoRoute(page: AttributionRoute.page),

    // Subtitle: Authentication Route (kept for the future sign-in, not reachable in the MVP flow)
    AutoRoute(page: AuthenticationRoute.page),

    // Subtitle: Debug Tools Routes
    AutoRoute(page: DebugToolsRoute.page),
  ];
}
