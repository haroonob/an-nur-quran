import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../models/models.dart';
import 'portion_picker_screen.dart';
import 'recite_launcher.dart';
import 'diary_screen.dart';

/// Practice any portion without affecting today's plan. The attempt is saved
/// in the Diary under the category you choose.
class FreePracticeScreen extends StatelessWidget {
  const FreePracticeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Free practice')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.secondaryContainer.withValues(alpha: .5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Free practice is not part of today\'s plan. It does not change '
              'today\'s progress.',
            ),
          ),
          const SizedBox(height: 20),
          const Text('Which diary should this practice be saved in?',
              style: TextStyle(fontSize: 16)),
          const SizedBox(height: 12),
          _choice(context, RevisionType.sabaq, 'Sabak',
              'The portion you are memorising'),
          _choice(context, RevisionType.sabqi, 'Sabqi',
              'Revising your current Parah'),
          _choice(context, RevisionType.manzil, 'Manzil',
              'Revising older memorised portions'),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.menu_book),
            label: const Text('Diary'),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DiaryScreen())),
          ),
        ],
      ),
    );
  }

  Widget _choice(
      BuildContext context, RevisionType type, String title, String subtitle) {
    return Card(
      child: ListTile(
        title: Text(title, style: const TextStyle(fontSize: 18)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _start(context, type, title),
      ),
    );
  }

  Future<void> _start(
      BuildContext context, RevisionType type, String title) async {
    final navigator = Navigator.of(context);
    final portion = await navigator.push<Portion>(MaterialPageRoute(
      builder: (_) => PortionPickerScreen(title: 'Free practice · $title'),
    ));
    if (portion == null || !context.mounted) return;
    // Log as free practice (does not count toward today), then open listener.
    context.read<AppState>().logRecitation(
          type: type,
          portion: portion,
          recited: portion.ayahCount,
          total: portion.ayahCount,
          withListener: true,
          countsToday: false,
        );
    if (!context.mounted) return;
    await recitePortion(context, portion, title: 'Free practice · $title');
  }
}
