import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ball_model.dart';
import '../models/live_state_model.dart';
import '../services/match_service.dart';
import '../utils/cricket_calculator.dart';
import 'match_provider.dart';

final scoringProvider =
    StateNotifierProvider.family<ScoringNotifier, LiveState?, String>(
  (ref, matchId) => ScoringNotifier(matchId, ref.read(matchServiceProvider)),
);

class ScoringNotifier extends StateNotifier<LiveState?> {
  final String matchId;
  final MatchService _matchService;

  ScoringNotifier(this.matchId, this._matchService) : super(null);

  void loadState(LiveState s) {
    state = s;
  }

  Future<void> recordBall(BallInput input) async {
    if (state == null) return;

    // Save history for undo
    final prev = state!.copyWith();
    prev.history.clear();
    state!.history.add(prev);
    if (state!.history.length > 10) state!.history.removeAt(0);

    // Calculate locally (instant)
    final newState = CricketCalculator.calculate(state!, input);
    newState.history = state!.history;

    // Optimistic update
    state = newState;

    // Write to Firestore
    try {
      await _matchService.updateLiveState(matchId, newState);
    } catch (_) {
      // Revert
      state = prev;
    }
  }

  Future<void> undoLastBall() async {
    if (state == null || state!.history.isEmpty) return;
    final prev = state!.history.removeLast();
    state = prev;
    await _matchService.updateLiveState(matchId, prev);
  }

  void setBowler(String bowlerId, String bowlerName) {
    if (state == null) return;
    final newState = state!.copyWith();
    newState.bowlerId = bowlerId;
    newState.bowlerName = bowlerName;
    newState.needsNewBowler = false;
    newState.history = state!.history;
    state = newState;
    _matchService.updateLiveState(matchId, newState);
  }
}