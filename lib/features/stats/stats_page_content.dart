import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_app/common/data/enum/badge_id.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/common/extension/learning_labels.dart';
import 'package:flutter_app/features/stats/stats_state.dart';

class StatsPageContent extends StatelessWidget {
  const StatsPageContent({required this.state, super.key});

  final StatsState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final accuracy = state.accuracyPercent;
    final earned = {for (final badge in state.badges) badge.id};
    final total14 = state.days.fold(0, (sum, day) => sum + day.answers);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(locale.statsLast14Days, style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                Semantics(
                  label: locale.statsChartSemantics(total14),
                  child: ExcludeSemantics(
                    child: SizedBox(
                      height: 160,
                      child: CustomPaint(
                        painter: DailyBarsPainter(
                          values: [for (final day in state.days) day.answers],
                          barColor: theme.colorScheme.primary,
                          todayColor: theme.colorScheme.tertiary,
                          axisColor: theme.colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(state.days.first.studyDay.substring(5), style: theme.textTheme.bodySmall),
                    Text(state.days.last.studyDay.substring(5), style: theme.textTheme.bodySmall),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        title: locale.statsAccuracy,
                        value: accuracy == null ? '-' : locale.statsAccuracyValue(accuracy),
                        caption: locale.statsTotalAnswers(state.totalAnswers),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatTile(
                        title: locale.statsStreak,
                        value: locale.homeStreakDays(state.streak),
                        caption: locale.statsBestStreak(state.bestStreak),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(locale.statsLeagueHistory, style: theme.textTheme.titleMedium),
                if (state.leagueHistory.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(locale.statsLeagueHistoryEmpty, style: theme.textTheme.bodyMedium),
                  )
                else
                  for (final week in state.leagueHistory)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.emoji_events_outlined),
                      title: Text(locale.statsLeagueRow(week.weekStart, week.tier.label(locale), week.xp)),
                    ),
                const SizedBox(height: 24),
                Text(locale.statsBadges, style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final badge in BadgeId.values) _BadgeTile(badge: badge, earned: earned.contains(badge)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.title, required this.value, required this.caption});

  final String title;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(value, style: theme.textTheme.headlineSmall),
            Text(caption, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.earned});

  final BadgeId badge;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    return Tooltip(
      message: earned ? badge.description(locale) : '${locale.badgeLocked} · ${badge.description(locale)}',
      child: SizedBox(
        width: 96,
        child: Column(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: earned ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest,
              child: Icon(
                earned ? Icons.emoji_events : Icons.lock_outline,
                color: earned ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              badge.title(locale),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: earned ? FontWeight.bold : null),
            ),
          ],
        ),
      ),
    );
  }
}

/// Answers per day as bars; the last bar is today.
class DailyBarsPainter extends CustomPainter {
  const DailyBarsPainter({
    required this.values,
    required this.barColor,
    required this.todayColor,
    required this.axisColor,
  });

  final List<int> values;
  final Color barColor;
  final Color todayColor;
  final Color axisColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final top = max(1, values.reduce(max));
    final slot = size.width / values.length;
    final barWidth = slot * 0.6;
    final paint = Paint();
    for (final (i, value) in values.indexed) {
      final height = value / top * (size.height - 2);
      final left = i * slot + (slot - barWidth) / 2;
      paint.color = i == values.length - 1 ? todayColor : barColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left, size.height - height, barWidth, height), const Radius.circular(3)),
        paint,
      );
    }
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = axisColor
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(DailyBarsPainter oldDelegate) =>
      !_sameValues(values, oldDelegate.values) ||
      barColor != oldDelegate.barColor ||
      todayColor != oldDelegate.todayColor ||
      axisColor != oldDelegate.axisColor;

  static bool _sameValues(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
