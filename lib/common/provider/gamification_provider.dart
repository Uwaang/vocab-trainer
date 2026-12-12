import 'package:flutter_app/common/data/entity/learning/earned_badge_entity.dart';
import 'package:flutter_app/common/data/entity/learning/gamification_entity.dart';
import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:flutter_app/common/usecase/learning/settle_day_use_case.dart';
import 'package:flutter_app/core/learning/rewards.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'gamification_provider.g.dart';

/// Streak, league and badges, settled up to today.
class GamificationSummary {
  const GamificationSummary({
    required this.state,
    required this.streak,
    required this.weekXp,
    required this.badges,
  });

  final GamificationEntity state;
  final int streak;
  final int weekXp;
  final List<EarnedBadgeEntity> badges;

  /// XP the current week is measured against; null during the first week.
  double? get leagueAverage => leagueBaseline(state);
}

@riverpod
Future<GamificationSummary> gamificationSummary(Ref ref) async {
  final deps = LearningDeps.of(ref);
  final settled = await settleDay(deps);
  final store = await deps.store;
  return GamificationSummary(
    state: settled.gamification,
    streak: settled.streak,
    weekXp: settled.weekXp,
    badges: await store.badges(),
  );
}
