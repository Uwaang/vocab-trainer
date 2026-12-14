import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/common/component/custom_snackbar/custom_snackbar_error.dart';
import 'package:flutter_app/common/extension/async_value.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/common/extension/learning_labels.dart';
import 'package:flutter_app/common/provider/card_states_provider.dart';
import 'package:flutter_app/common/provider/gamification_provider.dart';
import 'package:flutter_app/common/provider/today_summary_provider.dart';
import 'package:flutter_app/features/study_session/study_session_event.dart';
import 'package:flutter_app/features/study_session/study_session_page_content.dart';
import 'package:flutter_app/features/study_session/study_session_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class StudySessionPage extends ConsumerWidget {
  const StudySessionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(studySessionEventNotifierProvider, (_, event) => _onEvent(context, event));
    final state = ref.watch(studySessionProvider);
    final data = state.value;
    final inSummary = data == null || data.phase is StudyPhaseSummary;

    return PopScope(
      canPop: inSummary,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          _refreshHome(ref);
          return;
        }
        if (await _confirmExit(context) && context.mounted) {
          _refreshHome(ref);
          // Navigator.pop skips this PopScope; maybePop would ask again.
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('study_close'),
            icon: const Icon(Icons.close),
            tooltip: context.locale.studyExitConfirm,
            onPressed: () => context.router.maybePop(),
          ),
          titleSpacing: 0,
          title: data == null || inSummary
              ? null
              : Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(value: data.total == 0 ? 0 : (data.position - 1) / data.total),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      context.locale.studyProgress(data.position, data.total),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 20),
                  ],
                ),
        ),
        body: SafeArea(
          child: state.mapContentState(
            provider: studySessionProvider,
            data: (data) => StudySessionPageContent(
              state: data,
              onDone: () => context.router.maybePop(),
            ),
          ),
        ),
      ),
    );
  }

  void _refreshHome(WidgetRef ref) {
    ref
      ..invalidate(todaySummaryProvider)
      ..invalidate(gamificationSummaryProvider)
      ..invalidate(cardStatesProvider);
  }

  Future<bool> _confirmExit(BuildContext context) async {
    final locale = context.locale;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(locale.studyExitTitle),
        content: Text(locale.studyExitBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(locale.studyExitCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(locale.studyExitConfirm)),
        ],
      ),
    );
    return result ?? false;
  }

  void _onEvent(BuildContext context, StudySessionEvent? event) {
    if (event == null) return;
    final locale = context.locale;
    switch (event) {
      case StudySessionNearMiss():
        // Shown inline under the answer field, so the retry stays uncovered.
        break;
      case StudySessionSaveFailed():
        CustomSnackbarError(context: context, message: locale.studySaveFailed, optionalBottomSpacing: 72).show();
      case StudySessionGoalAchieved():
        _celebrate(context, icon: Icons.check_circle_outline, title: locale.studyGoalAchieved);
      case StudySessionBadgeEarned(:final badge):
        _celebrate(
          context,
          icon: Icons.emoji_events_outlined,
          title: locale.studyBadgeEarned(badge.title(locale)),
          body: badge.description(locale),
        );
      case StudySessionLeaguePromoted(:final tier):
        _celebrate(context, icon: Icons.trending_up, title: locale.studyLeaguePromoted(tier.label(locale)));
    }
  }

  /// Rewards are shown as dialogs: a snackbar would cover the answer buttons.
  void _celebrate(BuildContext context, {required IconData icon, required String title, String? body}) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(icon),
        title: Text(title),
        content: body == null ? null : Text(body),
        actions: [
          TextButton(
            key: const Key('study_reward_close'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.locale.generalClose),
          ),
        ],
      ),
    );
  }
}
