import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/quran_data.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'reader_screen.dart';

/// Lists the user's bookmarked ayahs and ayah notes. Tapping opens the reader.
class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final bookmarks = state.bookmarks;
    final notes = state.allNotes;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bookmarks & notes'),
          bottom: TabBar(tabs: [
            Tab(text: 'Bookmarks (${bookmarks.length})'),
            Tab(text: 'Notes (${notes.length})'),
          ]),
        ),
        body: TabBarView(
          children: [
            _list(context, bookmarks, empty: 'No bookmarks yet.'),
            _list(context, notes, empty: 'No notes yet.', showText: true),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<AyahNote> items,
      {required String empty, bool showText = false}) {
    if (items.isEmpty) {
      return Center(
        child: Text(empty, style: Theme.of(context).textTheme.bodyMedium),
      );
    }
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final n = items[i];
        final info = surahByNumber(n.surah);
        return ListTile(
          leading: CircleAvatar(
            backgroundColor:
                Theme.of(context).colorScheme.primaryContainer,
            child: Text('${n.surah}',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          title: Text('${info.nameEnglish} · ayah ${n.ayah}'),
          subtitle: showText && n.text.trim().isNotEmpty
              ? Text(n.text,
                  maxLines: 2, overflow: TextOverflow.ellipsis)
              : Text(info.nameArabic,
                  style: const TextStyle(fontSize: 16)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => ReaderScreen(surah: n.surah)),
          ),
        );
      },
    );
  }
}
