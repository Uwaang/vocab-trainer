import 'package:flutter_app/common/provider/gamification_provider.dart';
import 'package:flutter_app/common/provider/today_summary_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_state.g.dart';

class HomeState {
  const HomeState({required this.today, required this.gamification});

  final TodaySummary today;
  final GamificationSummary gamification;
}

@riverpod
Future<HomeState> homeState(Ref ref) async {
  final today = ref.watch(todaySummaryProvider.future);
  final gamification = ref.watch(gamificationSummaryProvider.future);
  return HomeState(today: await today, gamification: await gamification);
}
