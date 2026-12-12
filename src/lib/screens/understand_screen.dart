import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';
import '../data/audio_translation.dart';
import '../services/quran_api.dart';
import '../services/audio_service.dart';
import '../services/content_service.dart';
import '../services/tts_service.dart';
import '../services/font_service.dart';
import 'content_library_screen.dart';
import 'search_screen.dart';
import 'tafsir_sheet.dart';

/// "Understand" study view: pick a surah and an ayah range, then read each
/// ayah with its translation, and read or listen to its tafsir.
class UnderstandScreen extends StatefulWidget {
  const UnderstandScreen({super.key});
  @override
  State<UnderstandScreen> createState() => _UnderstandScreenState();
}

class _UnderstandScreenState extends State<UnderstandScreen> {
  final _api = QuranApi();
  final _audio = AudioService();
  int _surah = 1;
  int _from = 1;
  int _to = 7;
  List<SessionAyah>? _ayahs;
  final Map<int, Map<String, String>> _trans = {}; // ayah -> (editionId -> text)
  String? _fontFamily;
  bool _loading = false;
  String? _error;

  int get _ayahCount => surahByNumber(_surah).ayahCount;

  @override
  void dispose() {
    _audio.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final settings = state.settings;
    final script = QuranScript.values[settings.scriptIndex];
    final spec = specFor(script);
    setState(() {
      _loading = true;
      _error = null;
      _ayahs = null;
      _trans.clear();
    });
    try {
      _fontFamily = await fontService
          .ensureLoaded(script)
          .then<String?>((f) => f, onError: (_) => null);
      final items = await _api.getRange(
        fromSurah: _surah,
        fromAyah: _from,
        toSurah: _surah,
        toAyah: _to,
        edition: kReciters[settings.reciterIndex].edition,
        script: spec.assetTextKey,
      );
      for (final id in settings.activeTranslations) {
        for (final a in items) {
          final t =
              await ContentService.instance.translationForAyah(id, _surah, a.ayah);
          if (t != null) (_trans[a.ayah] ??= {})[id] = t;
        }
      }
      if (mounted) setState(() => _ayahs = items);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tafsirId = state.settings.activeTafsirId;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Understand'),
        actions: [
          IconButton(
            tooltip: 'Find a word across the Quran',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchScreen())),
          ),
          IconButton(
            tooltip: 'Translations & tafsir downloads',
            icon: const Icon(Icons.download),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ContentLibraryScreen())),
          ),
        ],
      ),
      body: Column(
        children: [
          _rangeBar(),
          const Divider(height: 1),
          Expanded(child: _content(tafsirId)),
        ],
      ),
    );
  }

  Widget _rangeBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        children: [
          Row(
            children: [
              const Text('Surah'),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: _surah,
                  items: [
                    for (final s in kSurahs)
                      DropdownMenuItem(
                          value: s.number,
                          child: Text('${s.number}. ${s.nameEnglish}')),
                  ],
                  onChanged: (v) => setState(() {
                    _surah = v!;
                    _from = 1;
                    _to = _ayahCount < 7 ? _ayahCount : 7;
                  }),
                ),
              ),
            ],
          ),
          Row(
            children: [
              const Text('Ayah'),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: _from,
                items: [
                  for (int i = 1; i <= _ayahCount; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: (v) => setState(() {
                  _from = v!;
                  if (_to < _from) _to = _from;
                }),
              ),
              const SizedBox(width: 10),
              const Text('to'),
              const SizedBox(width: 10),
              DropdownButton<int>(
                value: _to,
                items: [
                  for (int i = _from; i <= _ayahCount; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: (v) => setState(() => _to = v!),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.menu_book),
                label: const Text('Study'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _content(int? tafsirId) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Could not load: $_error')));
    }
    if (_ayahs == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text(
            'Pick a surah and ayah range, then tap Study to read the '
            'translation and tafsir side by side.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _ayahs!.length,
      separatorBuilder: (_, __) => const Divider(height: 28),
      itemBuilder: (_, i) => _ayahBlock(_ayahs![i], tafsirId),
    );
  }

  Widget _ayahBlock(SessionAyah a, int? tafsirId) {
    final state = context.read<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final trans = _trans[a.ayah] ?? {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Ayah ${a.ayah}',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.primary)),
        const SizedBox(height: 6),
        Text(a.text,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: TextStyle(
                fontFamily: _fontFamily, fontSize: 26, height: 1.9)),
        const SizedBox(height: 10),
        if (trans.isEmpty)
          Text('No translation active — add one from the download button.',
              style: Theme.of(context).textTheme.bodySmall)
        else
          for (final id in state.settings.activeTranslations)
            if (trans[id] != null) _transLine(id, trans[id]!, a.ayah),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.article_outlined, size: 18),
              label: const Text('Read tafsir'),
              onPressed: tafsirId == null
                  ? null
                  : () => showTafsirSheet(context,
                      tafsirId: tafsirId, surah: _surah, ayah: a.ayah),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.record_voice_over, size: 18),
              label: const Text('Listen tafsir'),
              onPressed:
                  tafsirId == null ? null : () => _listenTafsir(tafsirId, a.ayah),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.ondemand_video, size: 18),
              label: const Text('Dr. Israr (ruku)'),
              onPressed: () => _openIsrarTafsir(a.ayah),
            ),
          ],
        ),
      ],
    );
  }

  Widget _transLine(String id, String text, int ayah) {
    final ed = translationById(id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment:
            ed != null && ed.rtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(ed == null ? '' : '${ed.name} · ${ed.language}',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary)),
              ),
              if (ed != null && audioTranslationFor(ed.language) != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip:
                      'Play recited translation — ${audioTranslationFor(ed.language)!.reciter}',
                  icon: const Icon(Icons.headset, size: 18),
                  onPressed: () => _playRecordedTranslation(
                      audioTranslationFor(ed.language)!.edition, ayah),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Read aloud (device voice)',
                icon: const Icon(Icons.volume_up, size: 18),
                onPressed: () => _speak(text, ed?.language ?? 'English'),
              ),
            ],
          ),
          Text(text,
              textDirection:
                  ed != null && ed.rtl ? TextDirection.rtl : TextDirection.ltr,
              style: TextStyle(fontSize: ed != null && ed.rtl ? 18 : 15, height: 1.5)),
        ],
      ),
    );
  }

  Future<void> _listenTafsir(int tafsirId, int ayah) async {
    final messenger = ScaffoldMessenger.of(context);
    final lang = tafsirById(tafsirId)?.language ?? 'English';
    try {
      final html =
          await ContentService.instance.tafsirForAyah(tafsirId, _surah, ayah);
      final text = html
          .replaceAll(RegExp(r'<[^>]*>'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (text.isEmpty) {
        messenger.showSnackBar(
            const SnackBar(content: Text('No tafsir text for this ayah.')));
        return;
      }
      final ok = await TtsService.instance.speak(text, language: lang);
      if (!ok) {
        messenger.showSnackBar(SnackBar(
            content: Text('No $lang text-to-speech voice on this device.')));
      }
    } catch (e) {
      messenger
          .showSnackBar(SnackBar(content: Text('Could not load tafsir: $e')));
    }
  }

  Future<void> _playRecordedTranslation(String edition, int ayah) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final urls = await _api.getAudioUrls(_surah, edition);
      if (ayah - 1 < urls.length && urls[ayah - 1].isNotEmpty) {
        _audio.playUrl(urls[ayah - 1]);
        return;
      }
    } catch (_) {}
    messenger.showSnackBar(
        const SnackBar(content: Text('Recited translation unavailable.')));
  }

  Future<void> _openIsrarTafsir(int ayah) async {
    final messenger = ScaffoldMessenger.of(context);
    final name = surahByNumber(_surah).nameEnglish;
    final q = Uri.encodeComponent(
        'Dr Israr Ahmed Bayan ul Quran $name ayat $ayah');
    final uri = Uri.parse('https://www.youtube.com/results?search_query=$q');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not open YouTube.')));
    }
  }

  Future<void> _speak(String text, String language) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await TtsService.instance.speak(text, language: language);
    if (!ok) {
      messenger.showSnackBar(SnackBar(
          content: Text('No $language text-to-speech voice on this device.')));
    }
  }
}
