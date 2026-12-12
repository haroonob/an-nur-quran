import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';
import '../models/models.dart';

class RevisionScreen extends StatelessWidget {
  const RevisionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final due = state.dueRevisions;
    final upcoming = state.revisions
        .where((r) => r.dueDate.isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return Scaffold(
      appBar: AppBar(title: const Text('Revision')),
      body: state.revisions.isEmpty
          ? const _Empty()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _SectionHeader('Due now (${due.length})'),
                if (due.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Nothing due — everything is fresh. ✓'),
                  ),
                ...due.map((r) => _DueCard(item: r)),
                if (upcoming.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _SectionHeader('Upcoming'),
                  ...upcoming.map((r) => _UpcomingTile(item: r)),
                ],
              ],
            ),
    );
  }
}

class _DueCard extends StatelessWidget {
  final RevisionItem item;
  const _DueCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final info = surahByNumber(item.surah);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${info.nameEnglish}  ·  ${item.fromAyah}–${item.toAyah}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                Chip(
                  label: Text(item.type.label),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            Text('Strength box ${item.box}/5',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red),
                    icon: const Icon(Icons.replay),
                    label: const Text('Again'),
                    onPressed: () => state.reviewRevision(item, good: false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text('Good'),
                    onPressed: () => state.reviewRevision(item, good: true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingTile extends StatelessWidget {
  final RevisionItem item;
  const _UpcomingTile({required this.item});
  @override
  Widget build(BuildContext context) {
    final info = surahByNumber(item.surah);
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => context.read<AppState>().removeRevision(item),
      child: ListTile(
        leading: const Icon(Icons.schedule),
        title: Text('${info.nameEnglish} ${item.fromAyah}–${item.toAyah}'),
        subtitle: Text(
            '${item.type.label} · due ${DateFormat.MMMd().format(item.dueDate)}'),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      );
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.repeat, size: 48),
              const SizedBox(height: 12),
              const Text('No revisions yet',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                'Open a surah and tap "Add to revision" to start building '
                'your Sabaq / Sabqi / Manzil schedule.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
}
