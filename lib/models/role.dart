enum Team { town, mafia, solo }

enum RoleId {
  villager,
  mafia,
  doctor,
  detective,
  jester,
  vigilante,
  bodyguard,
  judge,
}

class RoleInfo {
  const RoleInfo({
    required this.id,
    required this.name,
    required this.team,
    required this.shortObjective,
    required this.nightPrompt,
    required this.nightActionLabel,
    required this.isCore,
    required this.canSelfTarget,
    required this.canConsecutiveSameTarget,
    required this.initialAmmo,
    required this.seesTeammates,
    required this.hasNightAction,
    required this.svgAsset,
    required this.balanceWeight,
  });

  final RoleId id;
  final String name;
  final Team team;
  final String shortObjective;
  final String nightPrompt;
  final String nightActionLabel;
  final bool isCore;
  final bool canSelfTarget;
  final bool canConsecutiveSameTarget;
  final int initialAmmo;
  final bool seesTeammates;
  final bool hasNightAction;
  final String svgAsset;
  final double balanceWeight;
}

const Map<RoleId, RoleInfo> kRoleCatalog = {
  RoleId.villager: RoleInfo(
    id: RoleId.villager,
    name: 'Civilian',
    team: Team.town,
    shortObjective: 'Find and vote out every Mafia member.',
    nightPrompt: 'Choose a player to keep watch over tonight.',
    nightActionLabel: 'Confirm Watch',
    isCore: true,
    canSelfTarget: false,
    canConsecutiveSameTarget: true,
    initialAmmo: 0,
    seesTeammates: false,
    hasNightAction: false,
    svgAsset: 'assets/svg/villager.svg',
    balanceWeight: 1.0,
  ),
  RoleId.mafia: RoleInfo(
    id: RoleId.mafia,
    name: 'Mafia',
    team: Team.mafia,
    shortObjective: 'Eliminate Town until Mafia outnumbers or ties non-Mafia.',
    nightPrompt: 'Choose a target to eliminate tonight.',
    nightActionLabel: 'Confirm Target',
    isCore: true,
    canSelfTarget: false,
    canConsecutiveSameTarget: true,
    initialAmmo: 0,
    seesTeammates: true,
    hasNightAction: true,
    svgAsset: 'assets/svg/mafia.svg',
    balanceWeight: -3.2,
  ),
  RoleId.doctor: RoleInfo(
    id: RoleId.doctor,
    name: 'Doctor',
    team: Team.town,
    shortObjective: 'Protect one player from elimination each night.',
    nightPrompt: 'Choose a player to protect tonight.',
    nightActionLabel: 'Confirm Protection',
    isCore: true,
    canSelfTarget: true,
    canConsecutiveSameTarget: false,
    initialAmmo: 0,
    seesTeammates: false,
    hasNightAction: true,
    svgAsset: 'assets/svg/doctor.svg',
    balanceWeight: 2.2,
  ),
  RoleId.detective: RoleInfo(
    id: RoleId.detective,
    name: 'Detective',
    team: Team.town,
    shortObjective: 'Investigate one player each night to uncover Mafia.',
    nightPrompt: 'Choose a player to investigate tonight.',
    nightActionLabel: 'Inspect File',
    isCore: true,
    canSelfTarget: false,
    canConsecutiveSameTarget: false,
    initialAmmo: 0,
    seesTeammates: false,
    hasNightAction: true,
    svgAsset: 'assets/svg/detective.svg',
    balanceWeight: 2.5,
  ),
  RoleId.jester: RoleInfo(
    id: RoleId.jester,
    name: 'Jester',
    team: Team.solo,
    shortObjective: 'Trick the Town into voting you out during the Day.',
    nightPrompt: 'Choose a player to keep watch over tonight.',
    nightActionLabel: 'Confirm Watch',
    isCore: false,
    canSelfTarget: false,
    canConsecutiveSameTarget: true,
    initialAmmo: 0,
    seesTeammates: false,
    hasNightAction: false,
    svgAsset: 'assets/svg/jester.svg',
    balanceWeight: -0.3,
  ),
  RoleId.vigilante: RoleInfo(
    id: RoleId.vigilante,
    name: 'Vigilante',
    team: Team.town,
    shortObjective: 'Use your single bullet wisely to eliminate a suspect.',
    nightPrompt: 'Optionally choose a player to shoot, or hold fire.',
    nightActionLabel: 'Confirm Choice',
    isCore: false,
    canSelfTarget: false,
    canConsecutiveSameTarget: true,
    initialAmmo: 1,
    seesTeammates: false,
    hasNightAction: true,
    svgAsset: 'assets/svg/vigilante.svg',
    balanceWeight: 1.8,
  ),
  RoleId.bodyguard: RoleInfo(
    id: RoleId.bodyguard,
    name: 'Bodyguard',
    team: Team.town,
    shortObjective: 'Guard a player each night and take the hit in their place.',
    nightPrompt: 'Choose a player to guard tonight.',
    nightActionLabel: 'Confirm Guard',
    isCore: false,
    canSelfTarget: false,
    canConsecutiveSameTarget: false,
    initialAmmo: 0,
    seesTeammates: false,
    hasNightAction: true,
    svgAsset: 'assets/svg/bodyguard.svg',
    balanceWeight: 1.7,
  ),
  RoleId.judge: RoleInfo(
    id: RoleId.judge,
    name: 'Judge',
    team: Team.town,
    shortObjective:
        'Once per game after a Day vote, choose a player to eliminate: Mafia dies (you stay hidden), or else you are eliminated.',
    nightPrompt: 'Choose a player to keep watch over tonight.',
    nightActionLabel: 'Confirm Watch',
    isCore: false,
    canSelfTarget: false,
    canConsecutiveSameTarget: true,
    initialAmmo: 0,
    seesTeammates: false,
    hasNightAction: false,
    svgAsset: 'assets/svg/judge.svg',
    balanceWeight: 1.8,
  ),
};

extension RoleIdX on RoleId {
  RoleInfo get info => kRoleCatalog[this]!;
}
