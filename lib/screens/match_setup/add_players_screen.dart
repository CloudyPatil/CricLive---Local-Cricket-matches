import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../models/match_model.dart';
import '../../models/player_model.dart';
import '../../providers/match_provider.dart';

class AddPlayersScreen extends ConsumerStatefulWidget {
  final MatchModel match;
  const AddPlayersScreen({super.key, required this.match});
  @override
  ConsumerState<AddPlayersScreen> createState() => _AddPlayersScreenState();
}

class _AddPlayersScreenState extends ConsumerState<AddPlayersScreen> {
  int _currentTeam = 0; // 0 = Team A, 1 = Team B
  final _uuid = const Uuid();
  late List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      widget.match.playersPerTeam,
      (_) => TextEditingController(),
    );
  }

  void _saveAndNext() {
    final names = _controllers.map((c) => c.text.trim()).toList();
    if (names.any((n) => n.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter all player names')),
      );
      return;
    }

    final players = names
        .map((n) => PlayerModel(id: _uuid.v4(), name: n))
        .toList();

    if (_currentTeam == 0) {
      widget.match.teamAPlayers = players;
      setState(() {
        _currentTeam = 1;
        for (var c in _controllers) c.clear();
      });
    } else {
      widget.match.teamBPlayers = players;
      ref.read(matchServiceProvider).updateMatchPlayers(widget.match);
      context.push('/toss', extra: widget.match);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teamName =
        _currentTeam == 0 ? widget.match.teamA : widget.match.teamB;

    return Scaffold(
      appBar: AppBar(title: Text('$teamName Players')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.match.playersPerTeam,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _controllers[i],
                  decoration: InputDecoration(
                    labelText: 'Player ${i + 1}',
                    prefixText: '${i + 1}. ',
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveAndNext,
                child: Text(_currentTeam == 0
                    ? 'Next: ${widget.match.teamB} Players →'
                    : 'Go to Toss →'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}