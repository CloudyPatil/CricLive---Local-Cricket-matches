import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/match_setup/create_match_screen.dart';
import '../screens/match_setup/add_players_screen.dart';
import '../screens/match_setup/toss_screen.dart';
import '../screens/scoring/scoring_screen.dart';
import '../screens/live_score/live_score_screen.dart';
import '../models/match_model.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    final user = FirebaseAuth.instance.currentUser;
    final loggingIn = state.matchedLocation == '/login';
    if (user == null && !loggingIn) return '/login';
    if (user != null && (loggingIn || state.matchedLocation == '/')) return '/home';
    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (_, __) => const SizedBox()),
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
    GoRoute(path: '/create-match', builder: (_, __) => const CreateMatchScreen()),
    GoRoute(
      path: '/add-players',
      builder: (_, state) => AddPlayersScreen(match: state.extra as MatchModel),
    ),
    GoRoute(
      path: '/toss',
      builder: (_, state) => TossScreen(match: state.extra as MatchModel),
    ),
    GoRoute(
      path: '/scoring/:matchId',
      builder: (_, state) => ScoringScreen(
        matchId: state.pathParameters['matchId']!,
        match: state.extra as MatchModel,
      ),
    ),
    GoRoute(
      path: '/live/:matchId',
      builder: (_, state) =>
          LiveScoreScreen(matchId: state.pathParameters['matchId']!),
    ),
  ],
);