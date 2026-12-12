import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../state/app_state.dart';
import '../models/models.dart';

/// A log of every recitation — Sabak, Sabqi, Manzil and free practice.
class DiaryScreen extends StatelessWidget {
  const DiaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final diary = context.watch<AppState>().diary;
    return Scaffold(
      appBar: AppBar(title: const Text('Diary')),
      body: diary.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Your recitations will appear here — Sabak, Sabqi, Manzil '
                  'and free practice.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              itemCount: diary.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) => _tile(context, diary[i]),
            ),
    );
  }

  Widget _tile(BuildContext context, DiaryEntry e) {
    final cs = Theme.of(context).colorScheme;
    final color = switch (e.type) {
      RevisionType.sabaq => Colors.green,
      RevisionType.sabqi => Colors.blue,
      RevisionType.manzil => Colors.deepPurple,
    };
    final label = switch (e.type) {
      RevisionType.sabaq => 'Sabak',
      RevisionType.sabqi => 'Sabqi',
      RevisionType.manzil => 'Manzil',
    };
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: .15),
        child: Icon(
          e.withListener ? Icons.mic : Icons.check,
          color: color,
          size: 20,
        ),
      ),
      title: Text(e.portion.describe(),
          maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '$label · ${e.recited}/${e.total} ayahs'
        '${e.mistakes > 0 ? ' · ${e.mistakes} mistakes' : ''}'
        '${e.countsToday ? '' : ' · free practice'}',
        style: TextStyle(color: cs.onSurfaceVariant),
      ),
      trailing: Text(
        DateFormat('d MMM\nHH:mm').format(e.at),
        textAlign: TextAlign.right,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}
