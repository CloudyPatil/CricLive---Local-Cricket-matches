import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../models/match_model.dart';
import '../models/live_state_model.dart';
import '../models/player_model.dart';

class MatchService {
  final _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = DateTime.now().millisecondsSinceEpoch;
    return String.fromCharCodes(
      List.generate(6, (i) => chars.codeUnitAt((rand + i * 7) % chars.length)),
    );
  }

  Future<MatchModel> createMatch({
    required String teamA,
    required String teamB,
    required int totalOvers,
    required int playersPerTeam,
  }) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final matchId = _uuid.v4();
    final code = _generateCode();

    final match = MatchModel(
      id: matchId,
      teamA: teamA,
      teamB: teamB,
      totalOvers: totalOvers,
      playersPerTeam: playersPerTeam,
      tossWonBy: '',
      tossDecision: '',
      status: 'setup',
      umpireId: uid,
      matchCode: code,
      teamAPlayers: [],
      teamBPlayers: [],
      createdAt: DateTime.now(),
    );

    await _db.collection('matches').doc(matchId).set(match.toMap());
    return match;
  }

  Future<void> updateMatchPlayers(MatchModel match) async {
    await _db.collection('matches').doc(match.id).update({
      'teamAPlayers': match.teamAPlayers.map((p) => p.toMap()).toList(),
      'teamBPlayers': match.teamBPlayers.map((p) => p.toMap()).toList(),
    });
  }

  Future<void> startMatch({
    required MatchModel match,
    required String tossWonBy,
    required String tossDecision,
    required String strikerId,
    required String nonStrikerId,
    required String bowlerId,
  }) async {
    await _db.collection('matches').doc(match.id).update({
      'tossWonBy': tossWonBy,
      'tossDecision': tossDecision,
      'status': 'live',
    });

    // Determine batting team
    String battingTeamKey = tossDecision == 'bat' ? tossWonBy : (tossWonBy == 'teamA' ? 'teamB' : 'teamA');
    List<PlayerModel> battingPlayers = battingTeamKey == 'teamA' ? match.teamAPlayers : match.teamBPlayers;
    List<PlayerModel> bowlingPlayers = battingTeamKey == 'teamA' ? match.teamBPlayers : match.teamAPlayers;

    // Build batting stats
    Map<String, dynamic> batting = {};
    for (int i = 0; i < battingPlayers.length; i++) {
      final p = battingPlayers[i];
      batting[p.id] = BattingStats(
        playerId: p.id,
        name: p.name,
        order: i + 1,
      ).toMap();
    }

    // Build bowling stats
    Map<String, dynamic> bowling = {};
    for (final p in bowlingPlayers) {
      bowling[p.id] = BowlingStats(
        playerId: p.id,
        name: p.name,
      ).toMap();
    }

    final strikerPlayer = battingPlayers.firstWhere((p) => p.id == strikerId);
    final nonStrikerPlayer = battingPlayers.firstWhere((p) => p.id == nonStrikerId);
    final bowlerPlayer = bowlingPlayers.firstWhere((p) => p.id == bowlerId);

    final liveState = LiveState(
      matchId: match.id,
      teamA: match.teamA,
      teamB: match.teamB,
      totalOvers: match.totalOvers,
      strikerId: strikerId,
      strikerName: strikerPlayer.name,
      nonStrikerId: nonStrikerId,
      nonStrikerName: nonStrikerPlayer.name,
      bowlerId: bowlerId,
      bowlerName: bowlerPlayer.name,
      battingStats: {
        for (var e in batting.entries)
          e.key: BattingStats.fromMap(Map<String, dynamic>.from(e.value))
      },
      bowlingStats: {
        for (var e in bowling.entries)
          e.key: BowlingStats.fromMap(Map<String, dynamic>.from(e.value))
      },
    );

    await _db
        .collection('matches')
        .doc(match.id)
        .collection('live')
        .doc('liveState')
        .set(liveState.toFirestoreMap());
  }

  Stream<List<MatchModel>> getLiveMatches() {
  return _db
      .collection('matches')
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots()
      .map((snap) => snap.docs
          .map((d) => MatchModel.fromMap(d.data()))
          .where((m) => m.status == 'live' || m.status == 'completed')
          .toList());
}

  Stream<LiveState?> liveStateStream(String matchId) {
    return _db
        .collection('matches')
        .doc(matchId)
        .collection('live')
        .doc('liveState')
        .snapshots()
        .map((snap) =>
            snap.exists ? LiveState.fromFirestore(snap.data()!) : null);
  }

  Future<MatchModel?> getMatchByCode(String code) async {
    final snap = await _db
        .collection('matches')
        .where('matchCode', isEqualTo: code.toUpperCase())
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return MatchModel.fromMap(snap.docs.first.data());
  }

  Future<MatchModel?> getMatch(String matchId) async {
    final doc = await _db.collection('matches').doc(matchId).get();
    if (!doc.exists) return null;
    return MatchModel.fromMap(doc.data()!);
  }

  Future<void> updateLiveState(String matchId, LiveState state) async {
    await _db
        .collection('matches')
        .doc(matchId)
        .collection('live')
        .doc('liveState')
        .set(state.toFirestoreMap());
  }

  Future<void> startSecondInnings({
    required String matchId,
    required LiveState firstInningsState,
    required String strikerId,
    required String strikerName,
    required String nonStrikerId,
    required String nonStrikerName,
    required String bowlerId,
    required String bowlerName,
    required List<PlayerModel> newBattingTeam,
    required List<PlayerModel> newBowlingTeam,
  }) async {
    final int target = firstInningsState.totalRuns + 1;

    Map<String, BattingStats> batting = {};
    for (int i = 0; i < newBattingTeam.length; i++) {
      final p = newBattingTeam[i];
      batting[p.id] = BattingStats(playerId: p.id, name: p.name, order: i + 1);
    }
    Map<String, BowlingStats> bowling = {};
    for (final p in newBowlingTeam) {
      bowling[p.id] = BowlingStats(playerId: p.id, name: p.name);
    }

    final newState = LiveState(
      matchId: matchId,
      teamA: firstInningsState.teamA,
      teamB: firstInningsState.teamB,
      totalOvers: firstInningsState.totalOvers,
      currentInnings: 2,
      strikerId: strikerId,
      strikerName: strikerName,
      nonStrikerId: nonStrikerId,
      nonStrikerName: nonStrikerName,
      bowlerId: bowlerId,
      bowlerName: bowlerName,
      target: target,
      runsNeeded: target,
      ballsRemaining: firstInningsState.totalOvers * 6,
      battingStats: batting,
      bowlingStats: bowling,
    );

    await _db
        .collection('matches')
        .doc(matchId)
        .collection('live')
        .doc('liveState')
        .set(newState.toFirestoreMap());
  }

  Future<void> completeMatch(String matchId, String result) async {
    await _db.collection('matches').doc(matchId).update({
      'status': 'completed',
      'result': result,
    });
  }

  Future<void> deleteMatch(String matchId) async {
  final live = await _db
      .collection('matches')
      .doc(matchId)
      .collection('live')
      .get();
  for (final d in live.docs) {
    await d.reference.delete();
  }
  await _db.collection('matches').doc(matchId).delete();
}
}

