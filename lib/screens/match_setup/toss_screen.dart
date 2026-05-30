import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/match_model.dart';
import '../../models/player_model.dart';
import '../../providers/match_provider.dart';

class TossScreen extends ConsumerStatefulWidget {
  final MatchModel match;
  const TossScreen({super.key, required this.match});
  @override
  ConsumerState<TossScreen> createState() => _TossScreenState();
}

class _TossScreenState extends ConsumerState<TossScreen> {
  String _tossWonBy = 'teamA';
  String _tossDecision = 'bat';
  String? _strikerId;
  String? _nonStrikerId;
  String? _bowlerId;
  bool _loading = false;

  List<PlayerModel> get _battingPlayers {
    String battingKey = _tossDecision == 'bat'
        ? _tossWonBy
        : (_tossWonBy == 'teamA' ? 'teamB' : 'teamA');
    return battingKey == 'teamA'
        ? widget.match.teamAPlayers
        : widget.match.teamBPlayers;
  }

  List<PlayerModel> get _bowlingPlayers {
    String battingKey = _tossDecision == 'bat'
        ? _tossWonBy
        : (_tossWonBy == 'teamA' ? 'teamB' : 'teamA');
    return battingKey == 'teamA'
        ? widget.match.teamBPlayers
        : widget.match.teamAPlayers;
  }

  Future<void> _startMatch() async {
    if (_strikerId == null || _nonStrikerId == null || _bowlerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select opening batsmen & bowler')),
      );
      return;
    }
    if (_strikerId == _nonStrikerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Striker and non-striker must be different')),
      );
      return;
    }
    setState(() => _loading = true);
    await ref.read(matchServiceProvider).startMatch(
          match: widget.match,
          tossWonBy: _tossWonBy,
          tossDecision: _tossDecision,
          strikerId: _strikerId!,
          nonStrikerId: _nonStrikerId!,
          bowlerId: _bowlerId!,
        );
    if (mounted) {
      setState(() => _loading = false);
      context.go('/scoring/${widget.match.id}', extra: widget.match);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Toss')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Toss won by:', style: TextStyle(fontWeight: FontWeight.w600)),
            RadioListTile(
              title: Text(widget.match.teamA),
              value: 'teamA',
              groupValue: _tossWonBy,
              onChanged: (v) => setState(() {
                _tossWonBy = v!;
                _strikerId = null;
                _nonStrikerId = null;
                _bowlerId = null;
              }),
            ),
            RadioListTile(
              title: Text(widget.match.teamB),
              value: 'teamB',
              groupValue: _tossWonBy,
              onChanged: (v) => setState(() {
                _tossWonBy = v!;
                _strikerId = null;
                _nonStrikerId = null;
                _bowlerId = null;
              }),
            ),
            const SizedBox(height: 16),
            const Text('Chose to:', style: TextStyle(fontWeight: FontWeight.w600)),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _tossDecision == 'bat' ? Colors.green : Colors.grey[800],
                    ),
                    onPressed: () => setState(() {
                      _tossDecision = 'bat';
                      _strikerId = null;
                      _nonStrikerId = null;
                      _bowlerId = null;
                    }),
                    child: const Text('🏏 BAT'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _tossDecision == 'bowl' ? Colors.green : Colors.grey[800],
                    ),
                    onPressed: () => setState(() {
                      _tossDecision = 'bowl';
                      _strikerId = null;
                      _nonStrikerId = null;
                      _bowlerId = null;
                    }),
                    child: const Text('🎾 BOWL'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text('Opening Batsmen:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _buildDropdown('Striker', _battingPlayers, _strikerId,
                (v) => setState(() => _strikerId = v)),
            const SizedBox(height: 12),
            _buildDropdown('Non-Striker', _battingPlayers, _nonStrikerId,
                (v) => setState(() => _nonStrikerId = v)),
            const SizedBox(height: 24),
            const Text('Opening Bowler:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _buildDropdown('Bowler', _bowlingPlayers, _bowlerId,
                (v) => setState(() => _bowlerId = v)),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _startMatch,
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('🏏 START MATCH'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown(String label, List<PlayerModel> players,
      String? value, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(labelText: label),
      items: players
          .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
          .toList(),
      onChanged: onChanged,
    );
  }
}