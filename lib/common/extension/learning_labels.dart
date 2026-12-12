import 'package:flutter_app/assets/app_localizations.gen.dart';
import 'package:flutter_app/common/data/enum/badge_id.dart';
import 'package:flutter_app/common/data/enum/league_tier.dart';
import 'package:flutter_app/core/learning/word_status.dart';

extension LeagueTierLabel on LeagueTier {
  String label(AppLocalizations locale) => switch (this) {
    LeagueTier.bronze => locale.leagueBronze,
    LeagueTier.silver => locale.leagueSilver,
    LeagueTier.gold => locale.leagueGold,
    LeagueTier.platinum => locale.leaguePlatinum,
    LeagueTier.diamond => locale.leagueDiamond,
  };
}

extension BadgeIdLabel on BadgeId {
  String title(AppLocalizations locale) => switch (this) {
    BadgeId.streak7 => locale.badgeStreak7,
    BadgeId.streak30 => locale.badgeStreak30,
    BadgeId.streak100 => locale.badgeStreak100,
    BadgeId.mastered10 => locale.badgeMastered10,
    BadgeId.mastered25 => locale.badgeMastered25,
    BadgeId.mastered50 => locale.badgeMastered50,
    BadgeId.mastered100 => locale.badgeMastered100,
    BadgeId.bandComplete => locale.badgeBandComplete,
    BadgeId.correct1000 => locale.badgeCorrect1000,
    BadgeId.correct5000 => locale.badgeCorrect5000,
  };

  String description(AppLocalizations locale) => switch (this) {
    BadgeId.streak7 => locale.badgeStreak7Description,
    BadgeId.streak30 => locale.badgeStreak30Description,
    BadgeId.streak100 => locale.badgeStreak100Description,
    BadgeId.mastered10 => locale.badgeMastered10Description,
    BadgeId.mastered25 => locale.badgeMastered25Description,
    BadgeId.mastered50 => locale.badgeMastered50Description,
    BadgeId.mastered100 => locale.badgeMastered100Description,
    BadgeId.bandComplete => locale.badgeBandCompleteDescription,
    BadgeId.correct1000 => locale.badgeCorrect1000Description,
    BadgeId.correct5000 => locale.badgeCorrect5000Description,
  };
}

extension WordLearningStatusLabel on WordLearningStatus {
  String label(AppLocalizations locale) => switch (this) {
    WordLearningStatus.notStarted => locale.statusNotStarted,
    WordLearningStatus.learning => locale.statusLearning,
    WordLearningStatus.mastered => locale.statusMastered,
  };
}
