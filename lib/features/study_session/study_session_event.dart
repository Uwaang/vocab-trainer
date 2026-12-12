import 'package:flutter_app/common/data/entity/exception/custom_exception.dart';
import 'package:flutter_app/common/data/enum/badge_id.dart';
import 'package:flutter_app/common/data/enum/league_tier.dart';
import 'package:flutter_app/core/riverpod/event_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'study_session_event.freezed.dart';

@freezed
sealed class StudySessionEvent with _$StudySessionEvent {
  const factory StudySessionEvent.nearMiss() = StudySessionNearMiss;
  const factory StudySessionEvent.saveFailed(CustomException error) = StudySessionSaveFailed;
  const factory StudySessionEvent.goalAchieved() = StudySessionGoalAchieved;
  const factory StudySessionEvent.badgeEarned(BadgeId badge) = StudySessionBadgeEarned;
  const factory StudySessionEvent.leaguePromoted(LeagueTier tier) = StudySessionLeaguePromoted;
}

final studySessionEventNotifierProvider = NotifierProvider.autoDispose<EventNotifier<StudySessionEvent?>, StudySessionEvent?>(
  EventNotifier.new,
);
