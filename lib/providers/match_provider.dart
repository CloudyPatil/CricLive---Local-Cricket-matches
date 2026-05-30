import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/match_model.dart';
import '../models/live_state_model.dart';
import '../services/match_service.dart';

final matchServiceProvider = Provider<MatchService>((ref) => MatchService());

final liveMatchesProvider = StreamProvider<List<MatchModel>>((ref) {
  return ref.watch(matchServiceProvider).getLiveMatches();
});

final liveStateProvider =
    StreamProvider.family<LiveState?, String>((ref, matchId) {
  return ref.watch(matchServiceProvider).liveStateStream(matchId);
});