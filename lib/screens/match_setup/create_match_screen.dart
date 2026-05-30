import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/match_provider.dart';

class CreateMatchScreen extends ConsumerStatefulWidget {
  const CreateMatchScreen({super.key});
  @override
  ConsumerState<CreateMatchScreen> createState() => _CreateMatchScreenState();
}

class _CreateMatchScreenState extends ConsumerState<CreateMatchScreen> {
  final _teamACtrl = TextEditingController();
  final _teamBCtrl = TextEditingController();
  int _overs = 5;
  int _players = 6;
  bool _loading = false;
  

  Future<void> _next() async {
    if (_teamACtrl.text.isEmpty || _teamBCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter both team names')),
      );
      return;
    }
    setState(() => _loading = true);
    final match = await ref.read(matchServiceProvider).createMatch(
          teamA: _teamACtrl.text.trim(),
          teamB: _teamBCtrl.text.trim(),
          totalOvers: _overs,
          playersPerTeam: _players,
        );
    if (mounted) {
      setState(() => _loading = false);
      context.push('/add-players', extra: match);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Match')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _teamACtrl,
              decoration: const InputDecoration(labelText: 'Team A Name'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _teamBCtrl,
              decoration: const InputDecoration(labelText: 'Team B Name'),
            ),
            const SizedBox(height: 24),
            const Text('Overs', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: List.generate(8, (i) => i + 3).map((o) {
                return ChoiceChip(
                  label: Text('$o'),
                  selected: _overs == o,
                  onSelected: (_) => setState(() => _overs = o),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            const Text('Players per team',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: List.generate(16, (i) => i + 5).map((p) {
                return ChoiceChip(
                  label: Text('$p'),
                  selected: _players == p,
                  onSelected: (_) => setState(() => _players = p),
                );
              }).toList(),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _next,
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Next: Add Players →'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}