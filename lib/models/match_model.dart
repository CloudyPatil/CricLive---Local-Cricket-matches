import 'player_model.dart';

class MatchModel {
  final String id;
  final String teamA;
  final String teamB;
  final int totalOvers;
  final int playersPerTeam;
  final String tossWonBy;
  final String tossDecision;
  String status;
  final String umpireId;
  final String matchCode;
  String? result;
  List<PlayerModel> teamAPlayers;
  List<PlayerModel> teamBPlayers;
  final DateTime createdAt;

  MatchModel({
    required this.id,
    required this.teamA,
    required this.teamB,
    required this.totalOvers,
    required this.playersPerTeam,
    required this.tossWonBy,
    required this.tossDecision,
    this.status = 'live',
    required this.umpireId,
    required this.matchCode,
    this.result,
    required this.teamAPlayers,
    required this.teamBPlayers,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'teamA': teamA,
        'teamB': teamB,
        'totalOvers': totalOvers,
        'playersPerTeam': playersPerTeam,
        'tossWonBy': tossWonBy,
        'tossDecision': tossDecision,
        'status': status,
        'umpireId': umpireId,
        'matchCode': matchCode,
        'result': result,
        'teamAPlayers': teamAPlayers.map((p) => p.toMap()).toList(),
        'teamBPlayers': teamBPlayers.map((p) => p.toMap()).toList(),
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory MatchModel.fromMap(Map<String, dynamic> m) => MatchModel(
        id: m['id'] ?? '',
        teamA: m['teamA'] ?? '',
        teamB: m['teamB'] ?? '',
        totalOvers: m['totalOvers'] ?? 20,
        playersPerTeam: m['playersPerTeam'] ?? 11,
        tossWonBy: m['tossWonBy'] ?? '',
        tossDecision: m['tossDecision'] ?? 'bat',
        status: m['status'] ?? 'live',
        umpireId: m['umpireId'] ?? '',
        matchCode: m['matchCode'] ?? '',
        result: m['result'],
        teamAPlayers: (m['teamAPlayers'] as List? ?? [])
            .map((p) => PlayerModel.fromMap(Map<String, dynamic>.from(p)))
            .toList(),
        teamBPlayers: (m['teamBPlayers'] as List? ?? [])
            .map((p) => PlayerModel.fromMap(Map<String, dynamic>.from(p)))
            .toList(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['createdAt'] ?? 0),
      );

  // Which team bats first
  String get battingFirstTeam =>
      tossDecision == 'bat' ? tossWonBy : (tossWonBy == 'teamA' ? 'teamB' : 'teamA');
}