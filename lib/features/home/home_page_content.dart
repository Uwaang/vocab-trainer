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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StreakCard(streak: gamification.streak, freezes: gamification.state.freezes, todayDone: today.goalAchieved),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Semantics(
                              label: locale.homeGoalRingSemantics(
                                today.reviewDone,
                                today.reviewTotal,
                                today.newDone,
                                today.newTotal,
                              ),
                              child: ExcludeSemantics(
                                child: SizedBox.square(
                                  dimension: 104,
                                  child: CustomPaint(
                                    painter: GoalRingPainter(
                                      review: _fraction(today.reviewDone, today.reviewTotal),
                                      fresh: _fraction(today.newDone, today.newTotal),
                                      reviewColor: theme.colorScheme.primary,
                                      freshColor: theme.colorScheme.tertiary,
                                      trackColor: theme.colorScheme.surfaceContainerHigh,
                                    ),
                                    child: Center(
                                      child: today.goalAchieved
                                          ? Icon(Icons.check_rounded, color: theme.colorScheme.primary, size: 36)
                                          : Text(
                                              '${(_overall(today) * 100).round()}%',
                                              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    today.goalAchieved ? locale.homeGoalDone : locale.homeTitle,
                                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 8),
                                  _Legend(
                                    color: theme.colorScheme.primary,
                                    text: locale.homeReviewProgress(today.reviewDone, today.reviewTotal),
                                  ),
                                  const SizedBox(height: 4),
                                  _Legend(
                                    color: theme.colorScheme.tertiary,
                                    text: locale.homeNewProgress(today.newDone, today.newTotal),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (today.reduction != NewQuotaReduction.none) ...[
                          const SizedBox(height: 16),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Icon(Icons.info_outline_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      today.reduction == NewQuotaReduction.halved ? locale.homeReducedHalf : locale.homeReducedZero,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        if (today.hasWork)
                          CustomButtonPrimary(key: const Key('home_start'), text: locale.homeStartButton, onPressed: onStart)
                        else
                          OutlinedButton.icon(
                            key: const Key('home_more_new'),
                            onPressed: onMoreNew,
                            icon: const Icon(Icons.add_rounded),
                            label: Text(locale.homeMoreNew),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: locale.homeTodayXpLabel,
                        value: '${today.todayXp}',
                        background: theme.colorScheme.tertiaryContainer,
                        foreground: theme.colorScheme.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        label: locale.homeWeekXpLabel,
                        value: '${gamification.weekXp}',
                        background: theme.colorScheme.surfaceContainerLowest,
                        foreground: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        label: locale.homeLeagueTierLabel,
                        value: gamification.state.tier.label(locale),
                        background: theme.colorScheme.primaryContainer,
                        foreground: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    leading: Icon(Icons.emoji_events_rounded, color: theme.colorScheme.tertiary),
                    title: Text(
                      '${locale.homeLeagueTitle} · ${gamification.state.tier.label(locale)}',
                      style: theme.textTheme.titleSmall,
                    ),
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

  static double _overall(TodaySummary today) {
    final total = today.reviewTotal + today.newTotal;
    return total == 0 ? 0 : (today.reviewDone + today.newDone) / total;
  }

  /// An empty part (no reviews due) shows an empty ring, matching the percentage beside it.
  static double _fraction(int done, int total) => total == 0 ? 0 : done / total;
}

/// Goal days over the last week, ending today.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak, required this.freezes, required this.todayDone});

  /// Shown streak; it includes today once today's goal is reached.
  final int streak;
  final int freezes;
  final bool todayDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final letters = locale.homeWeekdayLetters.characters.toList();
    final now = DateTime.now();
    final pastDays = todayDone ? streak - 1 : streak;
    final days = [
      for (var offset = 6; offset >= 0; offset--)
        (
          weekday: now.subtract(Duration(days: offset)).weekday,
          done: offset == 0 ? todayDone : offset <= pastDays,
          isToday: offset == 0,
        ),
    ];
    final doneCount = days.where((d) => d.done).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(locale.homeStreakTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(width: 6),
                Text(
                  locale.homeStreakDays(streak),
                  style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.tertiary, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Icon(Icons.ac_unit_rounded, size: 16, color: theme.colorScheme.primary),
                const SizedBox(width: 4),
                Text(
                  locale.homeFreezes(freezes),
                  style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Semantics(
              label: locale.homeStreakSemantics(doneCount),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final day in days)
                      Column(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: day.done ? theme.colorScheme.tertiary : theme.colorScheme.surfaceContainerHigh,
                              border: day.isToday && !day.done ? Border.all(color: theme.colorScheme.tertiary, width: 2) : null,
                            ),
                            child: day.done
                                ? Icon(Icons.local_fire_department_rounded, size: 20, color: theme.colorScheme.onTertiary)
                                : null,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            letters[day.weekday - 1],
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: day.isToday ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
                              fontWeight: day.isToday ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, required this.background, required this.foreground});

  final String label;
  final String value;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelMedium?.copyWith(color: foreground.withValues(alpha: 0.75))),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(color: foreground, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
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

  static const _stroke = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = min(size.width, size.height) / 2 - _stroke / 2;
    _ring(canvas, center, outer, review, reviewColor);
    _ring(canvas, center, outer - _stroke - 4, fresh, freshColor);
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
