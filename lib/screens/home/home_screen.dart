import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/match_provider.dart';
import '../../models/match_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchesAsync = ref.watch(liveMatchesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('🏏 CricLive'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ref.read(authServiceProvider).signOut();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Match code search
          Padding(
            padding: const EdgeInsets.all(16),
            child: _MatchCodeSearch(),
          ),
          Expanded(
            child: matchesAsync.when(
              data: (matches) => matches.isEmpty
                  ? const Center(child: Text('No live matches'))
                  : ListView.builder(
                      itemCount: matches.length,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemBuilder: (_, i) => _MatchCard(match: matches[i]),
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create-match'),
        label: const Text('New Match'),
        icon: const Icon(Icons.add),
      ),
    );
  }
}

class _MatchCodeSearch extends ConsumerStatefulWidget {
  @override
  ConsumerState<_MatchCodeSearch> createState() => _MatchCodeSearchState();
}

class _MatchCodeSearchState extends ConsumerState<_MatchCodeSearch> {
  final _ctrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _ctrl,
            decoration: const InputDecoration(
              hintText: 'Enter match code...',
              prefixIcon: Icon(Icons.search),
            ),
            textCapitalization: TextCapitalization.characters,
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: () async {
            final match = await ref
                .read(matchServiceProvider)
                .getMatchByCode(_ctrl.text.trim());
            if (match != null && context.mounted) {
              context.push('/live/${match.id}');
            } else if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Match not found')),
              );
            }
          },
          child: const Text('Join'),
        ),
      ],
    );
  }
}

class _MatchCard extends ConsumerWidget {
  final MatchModel match;
  const _MatchCard({required this.match});

  // Set your admin email here
  static const adminEmail = 'eightdropcart@gmail.com';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    final isUmpire = user?.uid == match.umpireId;
    final isAdmin = user?.email == adminEmail;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () async {
          // Umpire of live match → go to scoring
          if (isUmpire && match.status == 'live') {
            context.push('/scoring/${match.id}', extra: match);
          } else {
            context.push('/live/${match.id}');
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: match.status == 'live' ? Colors.red : Colors.grey,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      match.status.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Spacer(),
                  Text('Code: ${match.matchCode}',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.grey)),
                  if (isAdmin) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                      onPressed: () => _confirmDelete(context, ref),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${match.teamA} vs ${match.teamB}',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              if (isUmpire && match.status == 'live')
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('▶ Resume Scoring',
                      style: TextStyle(color: Colors.green, fontSize: 12)),
                ),
              if (match.result != null) ...[
                const SizedBox(height: 4),
                Text(match.result!,
                    style: const TextStyle(color: Colors.green)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Match?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(matchServiceProvider).deleteMatch(match.id);
    }
  }
}