import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/navigation/app_router.dart';
import 'package:flutter_app/common/provider/learning_settings_provider.dart';
import 'package:flutter_app/common/usecase/wordbook/load_wordbook_use_case.dart';
import 'package:flutter_app/core/flogger.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Loads the wordbook and settings behind the splash screen, then opens onboarding or the tabs.
@RoutePage()
class LandingPage extends ConsumerStatefulWidget {
  const LandingPage({super.key});

  @override
  ConsumerState<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends ConsumerState<LandingPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleLandingPageNavigation());
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SizedBox());
  }

  Future<void> _handleLandingPageNavigation() async {
    var onboarded = false;
    try {
      final wordbook = ref.read(wordbookProvider.future);
      onboarded = (await ref.read(learningSettingsProvider.future)).onboarded;
      await wordbook;
    } on Object catch (error, stackTrace) {
      Flogger.e('[LandingPage] Loading learning data failed: $error', stackTrace: stackTrace);
    }
    if (!mounted) return;

    FlutterNativeSplash.remove();
    if (onboarded) {
      Flogger.d('[LandingPage] Redirecting to Root page');
      await context.replaceRoute(const RootRoute());
    } else {
      Flogger.d('[LandingPage] Redirecting to Onboarding page');
      await context.replaceRoute(const OnboardingRoute());
    }
  }
}
