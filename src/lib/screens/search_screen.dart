import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';
import '../services/content_service.dart';
import 'reader_screen.dart';

enum _Mode { surah, ayah, translation }

/// Unified search: by surah (name/number), by ayah reference (e.g. 2:255),
/// or full-text within a downloaded translation.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  _Mode _mode = _Mode.surah;
  String _query = '';
  String? _editionId; // active translation to search
  List<TranslationHit> _hits = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    final active = context.read<AppState>().settings.activeTranslations;
    if (active.isNotEmpty) _editionId = active.first;
  }

  void _open(int surah, [int? ayah]) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => ReaderScreen(surah: surah, initialAyah: ayah)),
    );
  }

  Future<void> _runTranslationSearch() async {
    final id = _editionId;
    if (id == null || _query.trim().length < 2) {
      setState(() => _hits = []);
      return;
    }
    setState(() => _searching = true);
    final hits =
        await ContentService.instance.searchTranslation(id, _query.trim());
    if (mounted) {
      setState(() {
        _hits = hits;
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: SegmentedButton<_Mode>(
              segments: const [
                ButtonSegment(value: _Mode.surah, label: Text('Surah')),
                ButtonSegment(value: _Mode.ayah, label: Text('Ayah')),
                ButtonSegment(
                    value: _Mode.translation, label: Text('Translation')),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() {
                _mode = s.first;
                _hits = [];
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: _mode == _Mode.surah
                    ? 'Surah name or number…'
                    : _mode == _Mode.ayah
                        ? 'Ayah reference, e.g. 2:255'
                        : 'Words in the translation…',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _query = v),
              onSubmitted: (_) {
                if (_mode == _Mode.translation) _runTranslationSearch();
              },
            ),
          ),
          if (_mode == _Mode.translation) _editionPicker(),
          const Divider(height: 1),
          Expanded(child: _results()),
        ],
      ),
    );
  }

  Widget _editionPicker() {
    final downloaded =
        kTranslations.where((e) => true).toList(); // show all; guard on search
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Text('In:'),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _editionId,
              hint: const Text('Pick a translation'),
              items: [
                for (final e in downloaded)
                  DropdownMenuItem(
                      value: e.id, child: Text('${e.name} · ${e.language}')),
              ],
              onChanged: (v) => setState(() {
                _editionId = v;
                _hits = [];
              }),
            ),
          ),
          TextButton(
            onPressed: _runTranslationSearch,
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }

  Widget _results() {
    switch (_mode) {
      case _Mode.surah:
        return _surahResults();
      case _Mode.ayah:
        return _ayahResult();
      case _Mode.translation:
        return _translationResults();
    }
  }

  Widget _surahResults() {
    final q = _query.trim().toLowerCase();
    final list = kSurahs.where((s) {
      if (q.isEmpty) return true;
      return s.nameEnglish.toLowerCase().contains(q) ||
          s.nameTranslation.toLowerCase().contains(q) ||
          s.number.toString() == q;
    }).toList();
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (_, i) {
        final s = list[i];
        return ListTile(
          leading: CircleAvatar(child: Text('${s.number}')),
          title: Text(s.nameEnglish),
          subtitle: Text('${s.nameTranslation} · ${s.ayahCount} ayahs'),
          trailing: Text(s.nameArabic, style: const TextStyle(fontSize: 18)),
          onTap: () => _open(s.number),
        );
      },
    );
  }

  Widget _ayahResult() {
    final m = RegExp(r'^\s*(\d{1,3})\s*[:\s]\s*(\d{1,3})\s*$').firstMatch(_query);
    if (m == null) {
      return const _Hint(
          'Type a reference like 2:255 (surah : ayah) to jump straight to it.');
    }
    final surah = int.parse(m.group(1)!);
    final ayah = int.parse(m.group(2)!);
    if (surah < 1 || surah > 114) {
      return const _Hint('Surah must be between 1 and 114.');
    }
    final info = surahByNumber(surah);
    if (ayah < 1 || ayah > info.ayahCount) {
      return _Hint('${info.nameEnglish} has ${info.ayahCount} ayahs.');
    }
    return ListTile(
      leading: const Icon(Icons.my_location),
      title: Text('${info.nameEnglish} · Ayah $ayah'),
      subtitle: const Text('Open and scroll here'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(surah, ayah),
    );
  }

  Widget _translationResults() {
    if (_searching) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_editionId == null) {
      return const _Hint('Pick a translation above to search its text.');
    }
    if (_hits.isEmpty) {
      return const _Hint(
          'Type at least 2 letters and tap Search. Only downloaded '
          'translations can be searched (download in the Understand tab).');
    }
    return ListView.builder(
      itemCount: _hits.length,
      itemBuilder: (_, i) {
        final h = _hits[i];
        final info = surahByNumber(h.surah);
        return ListTile(
          dense: true,
          title: Text('${info.nameEnglish} ${h.surah}:${h.ayah}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(h.text,
              maxLines: 3, overflow: TextOverflow.ellipsis),
          onTap: () => _open(h.surah, h.ayah),
        );
      },
    );
  }
}

class _Hint extends StatelessWidget {
  final String text;
  const _Hint(this.text);
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium),
        ),
      );
}
