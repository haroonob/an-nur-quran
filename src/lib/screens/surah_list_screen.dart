import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';
import '../models/models.dart';
import '../widgets/responsive.dart';
import 'reader_screen.dart';
import 'search_screen.dart';
import 'recite_launcher.dart';

class SurahListScreen extends StatefulWidget {
  const SurahListScreen({super.key});
  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final q = _query.trim().toLowerCase();
    final list = kSurahs.where((s) {
      if (q.isEmpty) return true;
      return s.nameEnglish.toLowerCase().contains(q) ||
          s.nameTranslation.toLowerCase().contains(q) ||
          s.number.toString() == q;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recite'),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchScreen())),
          ),
        ],
      ),
      body: Column(
        children: [
          _startOptions(context, state),
          ContentWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search surah…',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: gridColumns(context) > 1
                ? _grid(context, state, list)
                : _list(context, state, list),
          ),
        ],
      ),
    );
  }

  Widget _startOptions(BuildContext context, AppState state) {
    final sabak = state.plan.sabak;
    final lastSurah = state.settings.lastReadSurah;
    final lastAyah = state.settings.lastReadAyah;
    final hasLast = state.hasLastRead;
    return ContentWidth(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.school, size: 18),
                label: const Text('Today\'s Sabak'),
                onPressed: sabak == null
                    ? null
                    : () => recitePortion(context, sabak,
                        title: 'Sabak · ${sabak.describe()}', staged: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.history, size: 18),
                label: const Text('Continue'),
                onPressed: !hasLast
                    ? null
                    : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReaderScreen(
                                surah: lastSurah, initialAyah: lastAyah),
                          ),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, AppState state, List<SurahInfo> list) {
    return ContentWidth(
      child: ListView.separated(
        itemCount: list.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) => _tile(context, state, list[i]),
      ),
    );
  }

  Widget _grid(BuildContext context, AppState state, List<SurahInfo> list) {
    final cols = gridColumns(context);
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        mainAxisExtent: 92,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: list.length,
      itemBuilder: (context, i) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: _tile(context, state, list[i]),
      ),
    );
  }

  Widget _tile(BuildContext context, AppState state, SurahInfo s) {
    final p = state.progressFor(s.number);
    final frac = p.memorizedAyahs / s.ayahCount;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: _statusColor(context, p.status),
        child: Text('${s.number}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
      ),
      title: Text(s.nameEnglish),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${s.nameTranslation} · ${s.ayahCount} ayahs · ${s.revelationType}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall),
          if (p.memorizedAyahs > 0) ...[
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: frac, minHeight: 4),
            ),
          ],
        ],
      ),
      trailing: Text(s.nameArabic, style: const TextStyle(fontSize: 20)),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ReaderScreen(surah: s.number)),
      ),
    );
  }

  Color _statusColor(BuildContext context, HifzStatus status) {
    switch (status) {
      case HifzStatus.memorized:
        return Theme.of(context).colorScheme.primary;
      case HifzStatus.inProgress:
        return Colors.orange;
      case HifzStatus.notStarted:
        return Theme.of(context).colorScheme.surfaceContainerHighest;
    }
  }
}
