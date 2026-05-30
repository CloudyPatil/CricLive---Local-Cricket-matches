import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/ball_model.dart';
import '../../models/live_state_model.dart';
import '../../models/match_model.dart';
import '../../models/player_model.dart';
import '../../providers/match_provider.dart';
import '../../providers/scoring_provider.dart';
import '../../services/match_service.dart';

class ScoringScreen extends ConsumerStatefulWidget {
  final String matchId;
  final MatchModel match;
  const ScoringScreen({super.key, required this.matchId, required this.match});
  @override
  ConsumerState<ScoringScreen> createState() => _ScoringScreenState();
}

class _ScoringScreenState extends ConsumerState<ScoringScreen> {
  @override
  void initState() {
    super.initState();
    // Load live state once
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final state = await ref
          .read(matchServiceProvider)
          .liveStateStream(widget.matchId)
          .first;
      if (state != null && mounted) {
        ref.read(scoringProvider(widget.matchId).notifier).loadState(state);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scoringProvider(widget.matchId));

    // Also sync from Firestore
    ref.listen(liveStateProvider(widget.matchId), (_, next) {
      next.whenData((liveState) {
        if (liveState != null) {
          final current = ref.read(scoringProvider(widget.matchId));
          if (current == null) {
            ref
                .read(scoringProvider(widget.matchId).notifier)
                .loadState(liveState);
          }
        }
      });
    });

    if (state == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // End of over - needs new bowler
    if (state.needsNewBowler && !state.inningsComplete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showSelectBowler(state);
      });
    }

    // Innings complete
    if (state.inningsComplete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleInningsComplete(state);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.match.teamA} vs ${widget.match.teamB}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.visibility),
            onPressed: () => context.push('/live/${widget.matchId}'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Score Header
          _ScoreHeader(state: state),
          // Batsmen
          _BatsmenRow(state: state),
          // Bowler
          _BowlerRow(state: state),
          // This over
          _OverBalls(state: state),
          const Divider(height: 1),
          // Scoring buttons
          Expanded(child: _ScoringButtons(state: state, matchId: widget.matchId)),
        ],
      ),
    );
  }

  void _showSelectBowler(LiveState state) {
    // Get bowling team players
    String battingKey = state.currentInnings == 1
        ? (widget.match.tossDecision == 'bat'
            ? widget.match.tossWonBy
            : (widget.match.tossWonBy == 'teamA' ? 'teamB' : 'teamA'))
        : (widget.match.tossDecision == 'bat'
            ? (widget.match.tossWonBy == 'teamA' ? 'teamB' : 'teamA')
            : widget.match.tossWonBy);

    final bowlingPlayers = battingKey == 'teamA'
        ? widget.match.teamBPlayers
        : widget.match.teamAPlayers;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SelectBowlerDialog(
        players: bowlingPlayers,
        currentBowlerId: state.bowlerId,
        onSelect: (id, name) {
          ref.read(scoringProvider(widget.matchId).notifier).setBowler(id, name);
        },
      ),
    );
  }

  void _handleInningsComplete(LiveState state) {
    if (state.currentInnings == 1) {
      // Show innings break
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _InningsBreakDialog(
          state: state,
          match: widget.match,
          onStartSecondInnings: (strikerId, strikerName, nonStrikerId,
              nonStrikerName, bowlerId, bowlerName) async {
            // Teams swap
            String inn1BattingKey = widget.match.tossDecision == 'bat'
                ? widget.match.tossWonBy
                : (widget.match.tossWonBy == 'teamA' ? 'teamB' : 'teamA');

            final newBattingPlayers = inn1BattingKey == 'teamA'
                ? widget.match.teamBPlayers
                : widget.match.teamAPlayers;
            final newBowlingPlayers = inn1BattingKey == 'teamA'
                ? widget.match.teamAPlayers
                : widget.match.teamBPlayers;

            await ref.read(matchServiceProvider).startSecondInnings(
                  matchId: widget.matchId,
                  firstInningsState: state,
                  strikerId: strikerId,
                  strikerName: strikerName,
                  nonStrikerId: nonStrikerId,
                  nonStrikerName: nonStrikerName,
                  bowlerId: bowlerId,
                  bowlerName: bowlerName,
                  newBattingTeam: newBattingPlayers,
                  newBowlingTeam: newBowlingPlayers,
                );
            final newState = await ref
                .read(matchServiceProvider)
                .liveStateStream(widget.matchId)
                .first;
            if (newState != null && mounted) {
              ref
                  .read(scoringProvider(widget.matchId).notifier)
                  .loadState(newState);
            }
          },
        ),
      );
    } else {
      // Match complete
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _MatchCompleteDialog(
          state: state,
          match: widget.match,
          onDone: () {
            context.go('/home');
          },
        ),
      );
    }
  }
}

// ── Score Header ──────────────────────────────────────────────────────────────
class _ScoreHeader extends StatelessWidget {
  final LiveState state;
  const _ScoreHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1B5E20),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              '${state.totalRuns}/${state.totalWickets}',
              style: const TextStyle(
                  fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Text('${state.oversDisplay} ov',
                style: const TextStyle(color: Colors.white70)),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('CRR: ${state.crr.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.white70)),
            if (state.target != null) ...[
              Text('Need ${state.runsNeeded} from ${state.ballsRemaining} balls',
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
              Text('RRR: ${state.rrr?.toStringAsFixed(2) ?? "-"}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ]),
        ],
      ),
    );
  }
}

// ── Batsmen Row ───────────────────────────────────────────────────────────────
class _BatsmenRow extends StatelessWidget {
  final LiveState state;
  const _BatsmenRow({required this.state});

  @override
  Widget build(BuildContext context) {
    final striker = state.battingStats[state.strikerId];
    final nonStriker = state.battingStats[state.nonStrikerId];

    return Container(
      color: const Color(0xFF1E1E1E),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          if (striker != null)
            _BatsmanRow(stats: striker, isStriker: true),
          if (nonStriker != null)
            _BatsmanRow(stats: nonStriker, isStriker: false),
        ],
      ),
    );
  }
}

class _BatsmanRow extends StatelessWidget {
  final BattingStats stats;
  final bool isStriker;
  const _BatsmanRow({required this.stats, required this.isStriker});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(isStriker ? '* ' : '  ',
              style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(stats.name,
                style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          Text('${stats.runs}(${stats.balls})',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Text('4s:${stats.fours} 6s:${stats.sixes}',
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(width: 8),
          Text('SR:${stats.strikeRate.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }
}

// ── Bowler Row ────────────────────────────────────────────────────────────────
class _BowlerRow extends StatelessWidget {
  final LiveState state;
  const _BowlerRow({required this.state});

  @override
  Widget build(BuildContext context) {
    final bowler = state.bowlingStats[state.bowlerId];
    if (bowler == null) return const SizedBox();
    return Container(
      color: const Color(0xFF121212),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.sports_cricket, size: 16, color: Colors.orange),
          const SizedBox(width: 8),
          Expanded(child: Text(bowler.name)),
          Text(
            '${bowler.oversStr}-${bowler.maidens}-${bowler.runs}-${bowler.wickets}  Eco:${bowler.economy.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

// ── This Over Balls ───────────────────────────────────────────────────────────
class _OverBalls extends StatelessWidget {
  final LiveState state;
  const _OverBalls({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Text('This over: ', style: TextStyle(color: Colors.grey)),
          ...state.currentOverBalls.map((b) => _BallChip(label: b)),
          Text('  Partnership: ${state.partnershipRuns}(${state.partnershipBalls})',
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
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
      width: 28,
      height: 28,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(
        child: Text(label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

// ── Scoring Buttons ───────────────────────────────────────────────────────────
class _ScoringButtons extends ConsumerWidget {
  final LiveState state;
  final String matchId;
  const _ScoringButtons({required this.state, required this.matchId});

  void _record(BuildContext context, WidgetRef ref, BallInput input) {
    ref.read(scoringProvider(matchId).notifier).recordBall(input);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Run buttons
          Row(
            children: [0, 1, 2, 3, 4, 6].map((r) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: _ScoringBtn(
                    label: r == 0 ? '●' : '$r',
                    color: r == 4
                        ? Colors.blue[700]!
                        : r == 6
                            ? Colors.purple[700]!
                            : Colors.grey[800]!,
                    onTap: () => _record(context, ref,
                        BallInput(runs: r, type: BallType.normal)),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          // Extras row
          Row(
            children: [
              _extraBtn(context, ref, 'WIDE', Colors.orange[800]!,
                  () => _showExtras(context, ref, BallType.wide, [0, 1, 2, 3, 4])),
              _extraBtn(context, ref, 'NO BALL', Colors.red[800]!,
                  () => _showExtras(context, ref, BallType.noBall, [0, 1, 2, 3, 4, 6])),
              _extraBtn(context, ref, 'BYE',Colors.teal[700]!,
                  () => _showExtras(context, ref, BallType.bye, [1, 2, 3, 4])),
              _extraBtn(context, ref, 'LEG BYE', Colors.teal[800]!,
                  () => _showExtras(context, ref, BallType.legBye, [1, 2, 3, 4])),
            ],
          ),
          const SizedBox(height: 8),
          // Wicket & Undo
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: _ScoringBtn(
                    label: '🔴 WICKET',
                    color: Colors.red[900]!,
                    height: 56,
                    onTap: () => _showWicket(context, ref, state),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: _ScoringBtn(
                    label: '↩ UNDO',
                    color: Colors.grey[700]!,
                    height: 56,
                    onTap: () => ref
                        .read(scoringProvider(matchId).notifier)
                        .undoLastBall(),
                  ),
                ),
              ),
            ],
          ),
          // Commentary
          if (state.lastBallText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                state.lastBallText,
                style: const TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  Widget _extraBtn(BuildContext context, WidgetRef ref, String label,
      Color color, VoidCallback onTap) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: _ScoringBtn(label: label, color: color, onTap: onTap, fontSize: 11),
      ),
    );
  }

  void _showExtras(BuildContext context, WidgetRef ref, BallType type, List<int> options) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        height: 120,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(type.name.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: options.map((r) {
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _record(context, ref,
                        BallInput(runs: r, type: type, extraRuns: 0));
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.grey[800],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                        child: Text('$r',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 18))),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _showWicket(BuildContext context, WidgetRef ref, LiveState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _WicketSheet(
        state: state,
        onConfirm: (input) {
          Navigator.pop(context);
          _record(context, ref, input);
        },
      ),
    );
  }
}

class _ScoringBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  final double height;
  final double fontSize;
  const _ScoringBtn({
    required this.label,
    required this.color,
    required this.onTap,
    this.height = 48,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: fontSize,
                color: Colors.white),
          ),
        ),
      ),
    );
  }
}

// ── Wicket Sheet ──────────────────────────────────────────────────────────────
class _WicketSheet extends StatefulWidget {
  final LiveState state;
  final Function(BallInput) onConfirm;
  const _WicketSheet({required this.state, required this.onConfirm});

  @override
  State<_WicketSheet> createState() => _WicketSheetState();
}

class _WicketSheetState extends State<_WicketSheet> {
  WicketType _type = WicketType.bowled;
  String? _dismissedId;
  String? _fielderName;
  String? _newBatsmanId;
  int _runsOnBall = 0;

  @override
  void initState() {
    super.initState();
    _dismissedId = widget.state.strikerId;
  }

  List<BattingStats> get _availableBatsmen {
    return widget.state.battingStats.values
        .where((b) => !b.isOut &&
            b.playerId != widget.state.strikerId &&
            b.playerId != widget.state.nonStrikerId)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('WICKET 🎯',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            // Who got out
            const Text('Who got out?', style: TextStyle(color: Colors.grey)),
            Row(
              children: [
                Radio(
                  value: widget.state.strikerId,
                  groupValue: _dismissedId,
                  onChanged: (v) => setState(() => _dismissedId = v),
                ),
                Expanded(
                    child: Text(
                        '${widget.state.strikerName} (Striker)')),
                Radio(
                  value: widget.state.nonStrikerId,
                  groupValue: _dismissedId,
                  onChanged: (v) => setState(() => _dismissedId = v),
                ),
                Expanded(
                    child: Text(
                        '${widget.state.nonStrikerName} (Non-Striker)')),
              ],
            ),
            const SizedBox(height: 12),
            // Dismissal type
            const Text('Dismissal Type:',
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: WicketType.values.map((t) {
                return ChoiceChip(
                  label: Text(t.name),
                  selected: _type == t,
                  onSelected: (_) => setState(() => _type = t),
                );
              }).toList(),
            ),
            // Fielder (if caught/stumped)
            if (_type == WicketType.caught || _type == WicketType.stumped) ...[
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(labelText: 'Fielder name'),
                onChanged: (v) => _fielderName = v,
              ),
            ],
            const SizedBox(height: 12),
            // Runs on ball
            const Text('Runs on this ball:', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Row(
              children: [0, 1, 2, 3].map((r) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('$r'),
                    selected: _runsOnBall == r,
                    onSelected: (_) => setState(() => _runsOnBall = r),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            // New batsman
            if (_availableBatsmen.isNotEmpty) ...[
              const Text('New Batsman:', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Select next batsman'),
                items: _availableBatsmen
                    .map((b) => DropdownMenuItem(
                        value: b.playerId, child: Text(b.name)))
                    .toList(),
                onChanged: (v) => setState(() => _newBatsmanId = v),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style:
                    ElevatedButton.styleFrom(backgroundColor: Colors.red[800]),
                onPressed: () {
                  widget.onConfirm(BallInput(
                    runs: _runsOnBall,
                    type: BallType.normal,
                    isWicket: true,
                    wicketType: _type,
                    dismissedPlayerId: _dismissedId,
                    fielderName: _fielderName,
                    newBatsmanId: _newBatsmanId,
                  ));
                },
                child: const Text('CONFIRM WICKET'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Dialogs ───────────────────────────────────────────────────────────────────
class _SelectBowlerDialog extends StatefulWidget {
  final List<PlayerModel> players;
  final String currentBowlerId;
  final Function(String id, String name) onSelect;
  const _SelectBowlerDialog({
    required this.players,
    required this.currentBowlerId,
    required this.onSelect,
  });

  @override
  State<_SelectBowlerDialog> createState() => _SelectBowlerDialogState();
}

class _SelectBowlerDialogState extends State<_SelectBowlerDialog> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select New Bowler'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: widget.players
            .where((p) => p.id != widget.currentBowlerId)
            .map((p) => RadioListTile(
                  title: Text(p.name),
                  value: p.id,
                  groupValue: _selectedId,
                  onChanged: (v) => setState(() => _selectedId = v),
                ))
            .toList(),
      ),
      actions: [
        ElevatedButton(
          onPressed: _selectedId == null
              ? null
              : () {
                  final player = widget.players.firstWhere((p) => p.id == _selectedId);
                  widget.onSelect(_selectedId!, player.name);
                  Navigator.pop(context);
                },
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}

class _InningsBreakDialog extends StatefulWidget {
  final LiveState state;
  final MatchModel match;
  final Function(String, String, String, String, String, String) onStartSecondInnings;
  const _InningsBreakDialog({
    required this.state,
    required this.match,
    required this.onStartSecondInnings,
  });

  @override
  State<_InningsBreakDialog> createState() => _InningsBreakDialogState();
}

class _InningsBreakDialogState extends State<_InningsBreakDialog> {
  String? _strikerId, _nonStrikerId, _bowlerId;

  // Teams swap for second innings
  String get _inn1BattingKey {
    return widget.match.tossDecision == 'bat'
        ? widget.match.tossWonBy
        : (widget.match.tossWonBy == 'teamA' ? 'teamB' : 'teamA');
  }

  List<PlayerModel> get _newBatters =>
      _inn1BattingKey == 'teamA' ? widget.match.teamBPlayers : widget.match.teamAPlayers;
  List<PlayerModel> get _newBowlers =>
      _inn1BattingKey == 'teamA' ? widget.match.teamAPlayers : widget.match.teamBPlayers;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Innings Break'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1st Innings: ${widget.state.totalRuns}/${widget.state.totalWickets}'),
            Text('Target: ${widget.state.totalRuns + 1}'),
            const SizedBox(height: 16),
            const Text('Select Opening Batsmen:',
                style: TextStyle(fontWeight: FontWeight.w600)),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Striker'),
              items: _newBatters
                  .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                  .toList(),
              onChanged: (v) => setState(() => _strikerId = v),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Non-Striker'),
              items: _newBatters
                  .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                  .toList(),
              onChanged: (v) => setState(() => _nonStrikerId = v),
            ),
            const SizedBox(height: 16),
            const Text('Opening Bowler:',
                style: TextStyle(fontWeight: FontWeight.w600)),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Bowler'),
              items: _newBowlers
                  .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                  .toList(),
              onChanged: (v) => setState(() => _bowlerId = v),
            ),
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: (_strikerId == null || _nonStrikerId == null || _bowlerId == null)
              ? null
              : () {
                  Navigator.pop(context);
                  final s = _newBatters.firstWhere((p) => p.id == _strikerId);
                  final ns = _newBatters.firstWhere((p) => p.id == _nonStrikerId);
                  final b = _newBowlers.firstWhere((p) => p.id == _bowlerId);
                  widget.onStartSecondInnings(
                      _strikerId!, s.name, _nonStrikerId!, ns.name, _bowlerId!, b.name);
                },
          child: const Text('Start 2nd Innings'),
        ),
      ],
    );
  }
}

class _MatchCompleteDialog extends StatelessWidget {
  final LiveState state;
  final MatchModel match;
  final VoidCallback onDone;
  const _MatchCompleteDialog(
      {required this.state, required this.match, required this.onDone});

  String get _result {
    if (state.target == null) return 'Match Complete';
    if (state.totalRuns > state.target!) {
      final wicketsLeft = state.maxWickets - state.totalWickets;
      return '${state.teamB} won by $wicketsLeft wickets';
    } else if (state.totalRuns == state.target! - 1) {
      return 'Match tied!';
    } else {
      final runDiff = state.target! - 1 - state.totalRuns;
      return '${state.teamA} won by $runDiff runs';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Match Complete! 🏆'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_result,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
      actions: [
        ElevatedButton(onPressed: onDone, child: const Text('Back to Home')),
      ],
    );
  }
}