import 'ball_model.dart';

class BattingStats {
  String playerId;
  String name;
  int runs;
  int balls;
  int fours;
  int sixes;
  bool isOut;
  String? dismissalInfo;
  int order;

  BattingStats({
    required this.playerId,
    required this.name,
    this.runs = 0,
    this.balls = 0,
    this.fours = 0,
    this.sixes = 0,
    this.isOut = false,
    this.dismissalInfo,
    required this.order,
  });

  double get strikeRate => balls > 0 ? (runs / balls) * 100 : 0;

  Map<String, dynamic> toMap() => {
        'playerId': playerId,
        'name': name,
        'runs': runs,
        'balls': balls,
        'fours': fours,
        'sixes': sixes,
        'isOut': isOut,
        'dismissalInfo': dismissalInfo,
        'order': order,
      };

  factory BattingStats.fromMap(Map<String, dynamic> m) => BattingStats(
        playerId: m['playerId'],
        name: m['name'],
        runs: m['runs'] ?? 0,
        balls: m['balls'] ?? 0,
        fours: m['fours'] ?? 0,
        sixes: m['sixes'] ?? 0,
        isOut: m['isOut'] ?? false,
        dismissalInfo: m['dismissalInfo'],
        order: m['order'] ?? 0,
      );
}

class BowlingStats {
  String playerId;
  String name;
  int balls;
  int runs;
  int wickets;
  int wides;
  int noBalls;
  int maidens;

  BowlingStats({
    required this.playerId,
    required this.name,
    this.balls = 0,
    this.runs = 0,
    this.wickets = 0,
    this.wides = 0,
    this.noBalls = 0,
    this.maidens = 0,
  });

  double get economy => balls > 0 ? (runs / balls) * 6 : 0;
  String get oversStr {
    int legalBalls = balls;
    return '${legalBalls ~/ 6}.${legalBalls % 6}';
  }

  Map<String, dynamic> toMap() => {
        'playerId': playerId,
        'name': name,
        'balls': balls,
        'runs': runs,
        'wickets': wickets,
        'wides': wides,
        'noBalls': noBalls,
        'maidens': maidens,
      };

  factory BowlingStats.fromMap(Map<String, dynamic> m) => BowlingStats(
        playerId: m['playerId'],
        name: m['name'],
        balls: m['balls'] ?? 0,
        runs: m['runs'] ?? 0,
        wickets: m['wickets'] ?? 0,
        wides: m['wides'] ?? 0,
        noBalls: m['noBalls'] ?? 0,
        maidens: m['maidens'] ?? 0,
      );
}

class FallOfWicket {
  final int wicketNo;
  final int score;
  final String over;
  final String playerName;
  final String dismissal;

  FallOfWicket({
    required this.wicketNo,
    required this.score,
    required this.over,
    required this.playerName,
    required this.dismissal,
  });

  Map<String, dynamic> toMap() => {
        'wicketNo': wicketNo,
        'score': score,
        'over': over,
        'playerName': playerName,
        'dismissal': dismissal,
      };

  factory FallOfWicket.fromMap(Map<String, dynamic> m) => FallOfWicket(
        wicketNo: m['wicketNo'],
        score: m['score'],
        over: m['over'],
        playerName: m['playerName'],
        dismissal: m['dismissal'],
      );
}

class LiveState {
  // Match info
  String matchId;
  String teamA;
  String teamB;
  int totalOvers;
  String status;
  int currentInnings;

  // Live score
  int totalRuns;
  int totalWickets;
  int currentOver;
  int currentBall;
  int totalLegalBalls;

  // Striker
  String strikerId;
  String strikerName;

  // Non-striker
  String nonStrikerId;
  String nonStrikerName;

  // Bowler
  String bowlerId;
  String bowlerName;

  // This over
  List<String> currentOverBalls;
  int currentOverRuns;
  int currentOverLegalBalls;

  // Extras
  int extrasTotal;
  int extrasWide;
  int extrasNoBall;
  int extrasBye;
  int extrasLegBye;

  // Rates
  double crr;
  int? target;
  double? rrr;
  int? runsNeeded;
  int? ballsRemaining;

  // Partnership
  int partnershipRuns;
  int partnershipBalls;

  // Commentary
  String lastBallText;

  // Flags
  bool needsNewBowler;
  bool inningsComplete;

  // Full stats (for scorecard)
  Map<String, BattingStats> battingStats;
  Map<String, BowlingStats> bowlingStats;
  List<FallOfWicket> fallOfWickets;

  // Undo history
  List<LiveState> history;

  LiveState({
    required this.matchId,
    required this.teamA,
    required this.teamB,
    required this.totalOvers,
    this.status = 'live',
    this.currentInnings = 1,
    this.totalRuns = 0,
    this.totalWickets = 0,
    this.currentOver = 0,
    this.currentBall = 0,
    this.totalLegalBalls = 0,
    required this.strikerId,
    required this.strikerName,
    required this.nonStrikerId,
    required this.nonStrikerName,
    required this.bowlerId,
    required this.bowlerName,
    List<String>? currentOverBalls,
    this.currentOverRuns = 0,
    this.currentOverLegalBalls = 0,
    this.extrasTotal = 0,
    this.extrasWide = 0,
    this.extrasNoBall = 0,
    this.extrasBye = 0,
    this.extrasLegBye = 0,
    this.crr = 0,
    this.target,
    this.rrr,
    this.runsNeeded,
    this.ballsRemaining,
    this.partnershipRuns = 0,
    this.partnershipBalls = 0,
    this.lastBallText = '',
    this.needsNewBowler = false,
    this.inningsComplete = false,
    Map<String, BattingStats>? battingStats,
    Map<String, BowlingStats>? bowlingStats,
    List<FallOfWicket>? fallOfWickets,
    List<LiveState>? history,
  })  : currentOverBalls = currentOverBalls ?? [],
        battingStats = battingStats ?? {},
        bowlingStats = bowlingStats ?? {},
        fallOfWickets = fallOfWickets ?? [],
        history = history ?? [];

  String get oversDisplay => '$currentOver.$currentBall';

  int get maxWickets => battingStats.length - 1;

  LiveState copyWith() {
    return LiveState(
      matchId: matchId,
      teamA: teamA,
      teamB: teamB,
      totalOvers: totalOvers,
      status: status,
      currentInnings: currentInnings,
      totalRuns: totalRuns,
      totalWickets: totalWickets,
      currentOver: currentOver,
      currentBall: currentBall,
      totalLegalBalls: totalLegalBalls,
      strikerId: strikerId,
      strikerName: strikerName,
      nonStrikerId: nonStrikerId,
      nonStrikerName: nonStrikerName,
      bowlerId: bowlerId,
      bowlerName: bowlerName,
      currentOverBalls: List.from(currentOverBalls),
      currentOverRuns: currentOverRuns,
      currentOverLegalBalls: currentOverLegalBalls,
      extrasTotal: extrasTotal,
      extrasWide: extrasWide,
      extrasNoBall: extrasNoBall,
      extrasBye: extrasBye,
      extrasLegBye: extrasLegBye,
      crr: crr,
      target: target,
      rrr: rrr,
      runsNeeded: runsNeeded,
      ballsRemaining: ballsRemaining,
      partnershipRuns: partnershipRuns,
      partnershipBalls: partnershipBalls,
      lastBallText: lastBallText,
      needsNewBowler: needsNewBowler,
      inningsComplete: inningsComplete,
      battingStats: {
        for (var e in battingStats.entries)
          e.key: BattingStats.fromMap(e.value.toMap())
      },
      bowlingStats: {
        for (var e in bowlingStats.entries)
          e.key: BowlingStats.fromMap(e.value.toMap())
      },
      fallOfWickets: List.from(fallOfWickets),
      history: [],
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'matchId': matchId,
        'teamA': teamA,
        'teamB': teamB,
        'totalOvers': totalOvers,
        'status': status,
        'currentInnings': currentInnings,
        'totalRuns': totalRuns,
        'totalWickets': totalWickets,
        'currentOver': currentOver,
        'currentBall': currentBall,
        'totalLegalBalls': totalLegalBalls,
        'strikerId': strikerId,
        'strikerName': strikerName,
        'nonStrikerId': nonStrikerId,
        'nonStrikerName': nonStrikerName,
        'bowlerId': bowlerId,
        'bowlerName': bowlerName,
        'currentOverBalls': currentOverBalls,
        'currentOverRuns': currentOverRuns,
        'extrasTotal': extrasTotal,
        'extrasWide': extrasWide,
        'extrasNoBall': extrasNoBall,
        'extrasBye': extrasBye,
        'extrasLegBye': extrasLegBye,
        'crr': crr,
        'target': target,
        'rrr': rrr,
        'runsNeeded': runsNeeded,
        'ballsRemaining': ballsRemaining,
        'partnershipRuns': partnershipRuns,
        'partnershipBalls': partnershipBalls,
        'lastBallText': lastBallText,
        'needsNewBowler': needsNewBowler,
        'inningsComplete': inningsComplete,
        'battingStats': {
          for (var e in battingStats.entries) e.key: e.value.toMap()
        },
        'bowlingStats': {
          for (var e in bowlingStats.entries) e.key: e.value.toMap()
        },
        'fallOfWickets': fallOfWickets.map((f) => f.toMap()).toList(),
        'lastUpdated': DateTime.now().millisecondsSinceEpoch,
      };

  factory LiveState.fromFirestore(Map<String, dynamic> m) {
    Map<String, BattingStats> batting = {};
    if (m['battingStats'] != null) {
      (m['battingStats'] as Map).forEach((k, v) {
        batting[k] = BattingStats.fromMap(Map<String, dynamic>.from(v));
      });
    }

    Map<String, BowlingStats> bowling = {};
    if (m['bowlingStats'] != null) {
      (m['bowlingStats'] as Map).forEach((k, v) {
        bowling[k] = BowlingStats.fromMap(Map<String, dynamic>.from(v));
      });
    }

    List<FallOfWicket> fow = [];
    if (m['fallOfWickets'] != null) {
      for (var f in (m['fallOfWickets'] as List)) {
        fow.add(FallOfWicket.fromMap(Map<String, dynamic>.from(f)));
      }
    }

    return LiveState(
      matchId: m['matchId'] ?? '',
      teamA: m['teamA'] ?? '',
      teamB: m['teamB'] ?? '',
      totalOvers: m['totalOvers'] ?? 20,
      status: m['status'] ?? 'live',
      currentInnings: m['currentInnings'] ?? 1,
      totalRuns: m['totalRuns'] ?? 0,
      totalWickets: m['totalWickets'] ?? 0,
      currentOver: m['currentOver'] ?? 0,
      currentBall: m['currentBall'] ?? 0,
      totalLegalBalls: m['totalLegalBalls'] ?? 0,
      strikerId: m['strikerId'] ?? '',
      strikerName: m['strikerName'] ?? '',
      nonStrikerId: m['nonStrikerId'] ?? '',
      nonStrikerName: m['nonStrikerName'] ?? '',
      bowlerId: m['bowlerId'] ?? '',
      bowlerName: m['bowlerName'] ?? '',
      currentOverBalls: List<String>.from(m['currentOverBalls'] ?? []),
      currentOverRuns: m['currentOverRuns'] ?? 0,
      extrasTotal: m['extrasTotal'] ?? 0,
      extrasWide: m['extrasWide'] ?? 0,
      extrasNoBall: m['extrasNoBall'] ?? 0,
      extrasBye: m['extrasBye'] ?? 0,
      extrasLegBye: m['extrasLegBye'] ?? 0,
      crr: (m['crr'] ?? 0).toDouble(),
      target: m['target'],
      rrr: m['rrr']?.toDouble(),
      runsNeeded: m['runsNeeded'],
      ballsRemaining: m['ballsRemaining'],
      partnershipRuns: m['partnershipRuns'] ?? 0,
      partnershipBalls: m['partnershipBalls'] ?? 0,
      lastBallText: m['lastBallText'] ?? '',
      needsNewBowler: m['needsNewBowler'] ?? false,
      inningsComplete: m['inningsComplete'] ?? false,
      battingStats: batting,
      bowlingStats: bowling,
      fallOfWickets: fow,
    );
  }
}