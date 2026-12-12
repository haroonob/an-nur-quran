import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';
import 'reader_screen.dart';
import 'session_setup_screen.dart';
import 'revision_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final pct = state.completionPercent;
    final goal = state.settings.dailyAyahGoal;
    final today = state.todayProgress;

    return Scaffold(
      appBar: AppBar(title: const Text('Memorize')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Streak + goal row
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.local_fire_department,
                  color: Colors.orange,
                  value: '${state.currentStreak}',
                  label: 'day streak',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.menu_book,
                  color: theme.colorScheme.primary,
                  value: '${state.memorizedSurahCount}',
                  label: 'surahs done',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Today's goal
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Today's goal",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('$today / $goal ayahs'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: goal == 0 ? 0 : (today / goal).clamp(0, 1),
                      minHeight: 12,
                    ),
                  ),
                  if (state.dailyGoalMet) ...[
                    const SizedBox(height: 8),
                    Text('✓ Goal reached — masha’Allah!',
                        style: TextStyle(color: theme.colorScheme.primary)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Overall completion
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                            value: pct, strokeWidth: 7),
                        Text('${(pct * 100).toStringAsFixed(1)}%',
                            style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Quran memorized',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text('${state.totalMemorizedAyahs} of $kTotalAyahs ayahs',
                            style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Due revisions
          Card(
            color: state.dueRevisions.isEmpty
                ? null
                : theme.colorScheme.primaryContainer,
            child: ListTile(
              leading: const Icon(Icons.repeat),
              title: Text(state.dueRevisions.isEmpty
                  ? 'No revisions due'
                  : '${state.dueRevisions.length} revisions due'),
              subtitle: const Text('Keep what you memorized strong'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const RevisionScreen())),
            ),
          ),
          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: () {
              // Continue from the first not-yet-memorized surah.
              final next = kSurahs.firstWhere(
                (s) => state.progressFor(s.number).memorizedAyahs < s.ayahCount,
                orElse: () => kSurahs.first,
              );
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => ReaderScreen(surah: next.number)),
              );
            },
            icon: const Icon(Icons.play_arrow),
            label: const Text('Continue memorizing'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SessionSetupScreen()),
            ),
            icon: const Icon(Icons.tune),
            label: const Text('New session (pick a range)'),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  const _StatCard(
      {required this.icon,
      required this.color,
      required this.value,
      required this.label});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(value,
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.bold)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
