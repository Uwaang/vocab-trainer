import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/navigation/app_router.dart';
import 'package:flutter_app/common/component/custom_snackbar/custom_snackbar_error.dart';
import 'package:flutter_app/common/extension/async_value.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/common/provider/gamification_provider.dart';
import 'package:flutter_app/common/provider/today_summary_provider.dart';
import 'package:flutter_app/common/usecase/learning/add_new_quota_use_case.dart';
import 'package:flutter_app/core/flogger.dart';
import 'package:flutter_app/features/home/home_page_content.dart';
import 'package:flutter_app/features/home/home_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeStateProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.locale.homeTitle), centerTitle: false),
      body: state.mapContentState(
        provider: homeStateProvider,
        data: (data) => RefreshIndicator(
          onRefresh: () {
            ref
              ..invalidate(todaySummaryProvider)
              ..invalidate(gamificationSummaryProvider);
            return ref.read(homeStateProvider.future);
          },
          child: HomePageContent(
            state: data,
            onStart: () => context.router.push(const StudySessionRoute()),
            onMoreNew: () async {
              try {
                await ref.read(addNewQuotaUseCaseProvider().future);
                ref.invalidate(todaySummaryProvider);
              } on Exception catch (error) {
                Flogger.e('[Home] Adding new words failed: $error');
                if (context.mounted) {
                  await CustomSnackbarError(context: context, message: context.locale.customExceptionGeneralMessage).show();
                }
              }
            },
          ),
        ),
      ),
    );
  }
}
