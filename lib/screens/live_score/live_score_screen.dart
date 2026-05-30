import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/live_state_model.dart';
import '../../providers/match_provider.dart';
import '../scoring/scoring_screen.dart';

class LiveScoreScreen extends ConsumerWidget {
  final String matchId;
  const LiveScoreScreen({super.key, required this.matchId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(liveStateProvider(matchId));

    return Scaffold(
      appBar: AppBar(title: const Text('Live Score')),
      body: stateAsync.when(
        data: (state) {
          if (state == null) {
            return const Center(child: Text('Match not found'));
          }
          return DefaultTabController(
            length: 2,
            child: Column(
              children: [
                // Score header
                _ScoreHeader(state: state),
                // Status bar
                _StatusBar(state: state),
                // Tab bar
                const TabBar(tabs: [
                  Tab(text: 'Live'),
                  Tab(text: 'Scorecard'),
                ]),
                Expanded(
                  child: TabBarView(children: [
                    _LiveTab(state: state),
                    _ScorecardTab(state: state),
                  ]),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _ScoreHeader extends StatelessWidget {
  final LiveState state;
  const _ScoreHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1B5E20),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            '${state.teamA} vs ${state.teamB}',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            '${state.totalRuns}/${state.totalWickets}',
            style: const TextStyle(
                color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
          ),
          Text(
            '${state.oversDisplay} overs  |  CRR: ${state.crr.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white70),
          ),
          if (state.target != null) ...[
            const SizedBox(height: 4),
            Text(
              'Target: ${state.target}  |  Need ${state.runsNeeded} from ${state.ballsRemaining} balls',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
            Text(
              'RRR: ${state.rrr?.toStringAsFixed(2) ?? "-"}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  final LiveState state;
  const _StatusBar({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFF1E1E1E),
      child: Column(
        children: [
          // Batsmen
          Row(
            children: [
              Expanded(
                child: _miniPlayer(
                    '* ${state.strikerName}',
                    '${state.battingStats[state.strikerId]?.runs ?? 0}'
                    '(${state.battingStats[state.strikerId]?.balls ?? 0})'),
              ),
              Expanded(
                child: _miniPlayer(
                    state.nonStrikerName,
                    '${state.battingStats[state.nonStrikerId]?.runs ?? 0}'
                    '(${state.battingStats[state.nonStrikerId]?.balls ?? 0})'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Bowler
          Row(
            children: [
              const Icon(Icons.sports_cricket, size: 14, color: Colors.orange),
              const SizedBox(width: 4),
              Text(
                '${state.bowlerName} ${state.bowlingStats[state.bowlerId]?.oversStr ?? "0.0"}'
                '-${state.bowlingStats[state.bowlerId]?.runs ?? 0}'
                '-${state.bowlingStats[state.bowlerId]?.wickets ?? 0}',
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Last 6 balls
          Row(
            children: [
              const Text('  ', style: TextStyle(color: Colors.grey, fontSize: 12)),
              ...state.currentOverBalls.map((b) => _BallChip(label: b)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniPlayer(String name, String score) {
    return Row(
      children: [
        Text(name, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
        const SizedBox(width: 4),
        Text(score, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }
}

class _LiveTab extends StatelessWidget {
  final LiveState state;
  const _LiveTab({required this.state});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Commentary
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Text('💬 ', style: TextStyle(fontSize: 18)),
              Expanded(child: Text(state.lastBallText)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Extras
        _SectionCard(
          title: 'Extras',
          child: Text(
            'Total: ${state.extrasTotal}  '
            '(Wd: ${state.extrasWide}  NB: ${state.extrasNoBall}  '
            'B: ${state.extrasBye}  LB: ${state.extrasLegBye})',
            style: const TextStyle(fontSize: 13),
          ),
        ),
        const SizedBox(height: 12),
        // Fall of wickets
        if (state.fallOfWickets.isNotEmpty)
          _SectionCard(
            title: 'Fall of Wickets',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: state.fallOfWickets.map((f) {
                return Text(
                  '${f.wicketNo}-${f.score} (${f.playerName}, ${f.over} ov)',
                  style: const TextStyle(fontSize: 12),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class _ScorecardTab extends StatelessWidget {
  final LiveState state;
  const _ScorecardTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final batters = state.battingStats.values.toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final bowlers = state.bowlingStats.values
        .where((b) => b.balls > 0 || b.wides > 0 || b.noBalls > 0)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Batting card
        _SectionCard(
          title: 'Batting',
          child: Table(
            columnWidths: const {
              0: FlexColumnWidth(2.5),
              1: FlexColumnWidth(1),
              2: FlexColumnWidth(1),
              3: FlexColumnWidth(0.8),
              4: FlexColumnWidth(0.8),
              5: FlexColumnWidth(1.2),
            },
            children: [
              _tableHeader(['Batsman', 'R', 'B', '4s', '6s', 'SR']),
              ...batters.map((b) => _batterRow(b, state)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Total
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Total: ${state.totalRuns}/${state.totalWickets} '
            '(${state.oversDisplay} ov)  Extras: ${state.extrasTotal}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        // Bowling card
        _SectionCard(
          title: 'Bowling',
          child: Table(
            columnWidths: const {
              0: FlexColumnWidth(2.5),
              1: FlexColumnWidth(0.8),
              2: FlexColumnWidth(0.8),
              3: FlexColumnWidth(0.8),
              4: FlexColumnWidth(0.8),
              5: FlexColumnWidth(1.2),
            },
            children: [
              _tableHeader(['Bowler', 'O', 'M', 'R', 'W', 'Eco']),
              ...bowlers.map((b) => _bowlerRow(b)),
            ],
          ),
        ),
      ],
    );
  }

  TableRow _tableHeader(List<String> cols) {
    return TableRow(
      decoration: const BoxDecoration(color: Color(0xFF2E2E2E)),
      children: cols
          .map((c) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Text(c,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey)),
              ))
          .toList(),
    );
  }

  TableRow _batterRow(BattingStats b, LiveState state) {
    bool isStriker = b.playerId == state.strikerId;
    bool isNonStriker = b.playerId == state.nonStrikerId;
    bool isBatting = isStriker || isNonStriker;

    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${isStriker ? "* " : ""}${b.name}',
                style: TextStyle(
                    fontWeight:
                        isBatting ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13),
              ),
              if (b.isOut)
                Text(b.dismissalInfo ?? '',
                    style: const TextStyle(fontSize: 10, color: Colors.grey)),
              if (isBatting && !b.isOut)
                const Text('batting',
                    style: TextStyle(fontSize: 10, color: Colors.green)),
            ],
          ),
        ),
        _cell('${b.runs}', bold: isBatting),
        _cell('${b.balls}'),
        _cell('${b.fours}'),
        _cell('${b.sixes}'),
        _cell(b.strikeRate.toStringAsFixed(0)),
      ],
    );
  }

  TableRow _bowlerRow(BowlingStats b) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(b.name, style: const TextStyle(fontSize: 13)),
        ),
        _cell(b.oversStr),
        _cell('${b.maidens}'),
        _cell('${b.runs}'),
        _cell('${b.wickets}', bold: b.wickets > 0),
        _cell(b.economy.toStringAsFixed(2)),
      ],
    );
  }

  Widget _cell(String text, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Text(
        text,
        style: TextStyle(
            fontSize: 12, fontWeight: bold ? FontWeight.bold : FontWeight.normal),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.green)),
          ),
          const Divider(height: 1, color: Color(0xFF2E2E2E)),
          Padding(padding: const EdgeInsets.all(12), child: child),
        ],
      ),
    );
  }
}

class _BallChip extends StatelessWidget {
  final String label;
  const _BallChip({required this.label});

  Color get color {
    if (label == 'W') return Colors.red;
    if (label == '4') return Colors.blue;
    if (label == '6') return Colors.purple;
    if (label == 'Wd' || label == 'Nb') return Colors.orange;
    return Colors.grey[700]!;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      width: 24,
      height: 24,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(
        child: Text(label,
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
      ),
    );
  }
}