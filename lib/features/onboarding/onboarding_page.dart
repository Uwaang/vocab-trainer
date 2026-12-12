import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/navigation/app_router.dart';
import 'package:flutter_app/common/data/entity/exception/custom_exception.dart';
import 'package:flutter_app/common/extension/async_value.dart';
import 'package:flutter_app/features/onboarding/onboarding_page_content.dart';
import 'package:flutter_app/features/onboarding/onboarding_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingStateProvider);
    return Scaffold(
      body: SafeArea(
        child: state.mapContentState(
          provider: onboardingStateProvider,
          data: (data) => OnboardingPageContent(
            state: data,
            onSelect: ref.read(onboardingStateProvider.notifier).select,
            onStart: () async {
              final saved = await ref.read(onboardingStateProvider.notifier).complete();
              if (!context.mounted) return;
              if (saved) {
                await context.router.replaceAll([const RootRoute()]);
              } else {
                await const CustomException.general().showErrorSnackbar(context: context);
              }
            },
          ),
        ),
      ),
    );
  }
}
