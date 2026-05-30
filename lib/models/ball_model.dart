enum BallType { normal, wide, noBall, bye, legBye }
enum WicketType { bowled, caught, runOut, stumped, lbw, hitWicket, retiredHurt }

class BallInput {
  final int runs;
  final BallType type;
  final bool isWicket;
  final WicketType? wicketType;
  final int extraRuns;
  final String? dismissedPlayerId;
  final String? fielderName;
  final String? newBatsmanId;

  BallInput({
    required this.runs,
    required this.type,
    this.isWicket = false,
    this.wicketType,
    this.extraRuns = 0,
    this.dismissedPlayerId,
    this.fielderName,
    this.newBatsmanId,
  });
}