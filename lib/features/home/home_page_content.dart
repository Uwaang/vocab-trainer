import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_app/common/component/custom_button/custom_button_primary.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/common/extension/learning_labels.dart';
import 'package:flutter_app/common/provider/today_summary_provider.dart';
import 'package:flutter_app/features/home/home_state.dart';

class HomePageContent extends StatelessWidget {
  const HomePageContent({
    required this.state,
    required this.onStart,
    required this.onMoreNew,
    super.key,
  });

  final HomeState state;
  final VoidCallback onStart;
  final VoidCallback onMoreNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final today = state.today;
    final gamification = state.gamification;
    final average = gamification.leagueAverage;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.local_fire_department_outlined),
                      label: Text(locale.homeStreakDays(gamification.streak)),
                    ),
                    Chip(
                      avatar: const Icon(Icons.ac_unit),
                      label: Text(locale.homeFreezes(gamification.state.freezes)),
                    ),
                    Chip(avatar: const Icon(Icons.bolt), label: Text(locale.homeTodayXp(today.todayXp))),
                  ],
                ),
                const SizedBox(height: 24),
                Semantics(
                  label: locale.homeGoalRingSemantics(today.reviewDone, today.reviewTotal, today.newDone, today.newTotal),
                  child: ExcludeSemantics(
                    child: SizedBox.square(
                      dimension: 220,
                      child: CustomPaint(
                        painter: GoalRingPainter(
                          review: _fraction(today.reviewDone, today.reviewTotal),
                          fresh: _fraction(today.newDone, today.newTotal),
                          reviewColor: theme.colorScheme.primary,
                          freshColor: theme.colorScheme.tertiary,
                          trackColor: theme.colorScheme.surfaceContainerHighest,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (today.goalAchieved) Icon(Icons.check_circle, color: theme.colorScheme.primary, size: 36),
                              Text(locale.homeReviewProgress(today.reviewDone, today.reviewTotal), style: theme.textTheme.titleMedium),
                              Text(locale.homeNewProgress(today.newDone, today.newTotal), style: theme.textTheme.titleMedium),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (today.goalAchieved)
                  Text(
                    locale.homeGoalDone,
                    style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary),
                    textAlign: TextAlign.center,
                  ),
                if (today.reduction != NewQuotaReduction.none)
                  Card.filled(
                    child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(today.reduction == NewQuotaReduction.halved ? locale.homeReducedHalf : locale.homeReducedZero),
                    ),
                  ),
                const SizedBox(height: 16),
                if (today.hasWork)
                  CustomButtonPrimary(key: const Key('home_start'), text: locale.homeStartButton, onPressed: onStart)
                else
                  OutlinedButton.icon(
                    key: const Key('home_more_new'),
                    onPressed: onMoreNew,
                    icon: const Icon(Icons.add),
                    label: Text(locale.homeMoreNew),
                  ),
                const SizedBox(height: 24),
                Card.outlined(
                  child: ListTile(
                    leading: const Icon(Icons.emoji_events_outlined),
                    title: Text('${locale.homeLeagueTitle} · ${gamification.state.tier.label(locale)}'),
                    subtitle: Text(locale.homeLeagueXp(gamification.weekXp, average == null ? '-' : average.round())),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static double _fraction(int done, int total) => total == 0 ? 1 : done / total;
}

/// Two concentric progress rings: reviews outside, new words inside.
class GoalRingPainter extends CustomPainter {
  const GoalRingPainter({
    required this.review,
    required this.fresh,
    required this.reviewColor,
    required this.freshColor,
    required this.trackColor,
  });

  final double review;
  final double fresh;
  final Color reviewColor;
  final Color freshColor;
  final Color trackColor;

  static const _stroke = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = min(size.width, size.height) / 2 - _stroke / 2;
    _ring(canvas, center, outer, review, reviewColor);
    _ring(canvas, center, outer - _stroke - 6, fresh, freshColor);
  }

  void _ring(Canvas canvas, Offset center, double radius, double value, Color color) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * pi, false, paint..color = trackColor);
    final sweep = value.clamp(0.0, 1.0) * 2 * pi;
    if (sweep > 0) canvas.drawArc(rect, -pi / 2, sweep, false, paint..color = color);
  }

  @override
  bool shouldRepaint(GoalRingPainter oldDelegate) =>
      review != oldDelegate.review ||
      fresh != oldDelegate.fresh ||
      reviewColor != oldDelegate.reviewColor ||
      freshColor != oldDelegate.freshColor ||
      trackColor != oldDelegate.trackColor;
}
