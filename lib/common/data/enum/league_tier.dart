/// Weekly league tiers, lowest first.
enum LeagueTier {
  bronze,
  silver,
  gold,
  platinum,
  diamond;

  LeagueTier get promoted => this == LeagueTier.values.last ? this : LeagueTier.values[index + 1];
  LeagueTier get demoted => this == LeagueTier.values.first ? this : LeagueTier.values[index - 1];
}
