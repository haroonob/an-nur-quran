import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../services/audio_service.dart';
import '../services/font_service.dart';
import 'memorize_screen.dart';
import 'mushaf_page_screen.dart';
import 'taj_mushaf_screen.dart';
import '../services/mushaf_service.dart';
import '../services/content_service.dart';
import '../widgets/responsive.dart';
import 'tafsir_sheet.dart';

class ReaderScreen extends StatefulWidget {
  final int surah;
  const ReaderScreen({super.key, required this.surah});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _api = QuranApi();
  final _audio = AudioService();
  List<Ayah>? _ayahs;
  String? _error;
  String? _fontFamily;
  int? _playingIndex;
  // editionId -> ayah-ordered translation lines, for active downloaded packs.
  final Map<String, List<String>> _translations = {};

  @override
  void initState() {
    super.initState();
    _load();
    _audio.currentIndexStream.listen((i) {
      if (mounted) setState(() => _playingIndex = i);
    });
  }

  Future<void> _load() async {
    final settings = context.read<AppState>().settings;
    final script = QuranScript.values[settings.scriptIndex];
    final spec = specFor(script);
    try {
      // Load font (downloads on first use) in parallel with text/audio.
      // Font failure is non-fatal — we fall back to the system font.
      final fontFut = fontService.ensureLoaded(script).then<void>((f) {
        _fontFamily = f;
      }, onError: (_) {
        _fontFamily = null;
      });
      final ayahs = await _api.getSurah(widget.surah,
          edition: kReciters[settings.reciterIndex].edition,
          script: spec.assetTextKey);
      await fontFut;
      await _loadTranslations();
      if (mounted) setState(() => _ayahs = ayahs);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _loadTranslations() async {
    _translations.clear();
    final settings = context.read<AppState>().settings;
    if (!settings.showTranslation) return;
    for (final id in settings.activeTranslations) {
      try {
        final lines = await ContentService.instance
            .translationForSurah(id, widget.surah);
        if (lines != null) _translations[id] = lines;
      } catch (_) {/* skip a pack that fails */}
    }
  }

  /// Translation widgets to show under an ayah (one per active pack).
  List<Widget> _translationLines(int ayahNumber) {
    if (_translations.isEmpty) return const [];
    final out = <Widget>[];
    for (final id in context.read<AppState>().settings.activeTranslations) {
      final lines = _translations[id];
      if (lines == null || ayahNumber - 1 >= lines.length) continue;
      final ed = translationById(id);
      out.add(Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: ed != null && ed.rtl
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (ed != null)
              Text(ed.name,
                  style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600)),
            Text(
              lines[ayahNumber - 1],
              textDirection: ed != null && ed.rtl
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              style: TextStyle(fontSize: ed != null && ed.rtl ? 18 : 14.5, height: 1.5),
            ),
          ],
        ),
      ));
    }
    return out;
  }

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = surahByNumber(widget.surah);
    final state = context.watch<AppState>();
    final p = state.progressFor(widget.surah);
    final fontSize = state.settings.arabicFontSize;

    return Scaffold(
      appBar: AppBar(
        title: Text(info.nameEnglish),
        actions: [
          IconButton(
            tooltip: 'Mushaf page view',
            icon: const Icon(Icons.menu_book),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(context);
              final layout = context.read<AppState>().settings.mushafLayoutIndex;
              try {
                if (layout == 1) {
                  // Taj Indo-Pak 16-line (downloads on demand inside screen).
                  navigator.push(MaterialPageRoute(
                    builder: (_) => TajMushafScreen(
                      initialSurah: widget.surah,
                      title: '${info.nameEnglish} · Taj 16-line',
                    ),
                  ));
                } else {
                  final pages = await mushafService.pagesForSurah(widget.surah);
                  navigator.push(MaterialPageRoute(
                    builder: (_) => MushafPageScreen(
                      initialPage: pages.first,
                      title: '${info.nameEnglish} · Mushaf',
                    ),
                  ));
                }
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Could not open Mushaf: $e')),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Memorize / test',
            icon: const Icon(Icons.psychology_alt),
            onPressed: _ayahs == null
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MemorizeScreen(
                          title:
                              'Memorize · ${surahByNumber(widget.surah).nameEnglish}',
                          fontFamily: _fontFamily,
                          items: [
                            for (final a in _ayahs!)
                              SessionAyah(
                                surah: widget.surah,
                                ayah: a.numberInSurah,
                                text: a.text,
                                audioUrl: a.audioUrl,
                              ),
                          ],
                        ),
                      ),
                    ),
          ),
        ],
      ),
      body: _body(info, p, fontSize),
      bottomNavigationBar: _ayahs == null ? null : _bottomBar(state, info, p),
    );
  }

  Widget _body(SurahInfo info, SurahProgress p, double fontSize) {
    if (_error != null) {
      return _ErrorView(message: _error!, onRetry: () {
        setState(() => _error = null);
        _load();
      });
    }
    if (_ayahs == null) {
      return const Center(child: CircularProgressIndicator());
    }
    // Ruku markers are shown only for the Indo-Pak script.
    final isIndoPak = context.read<AppState>().settings.scriptIndex == 1;
    return ContentWidth(
      maxWidth: 820,
      child: ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _ayahs!.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(
            children: [
              Text(info.nameArabic,
                  style: TextStyle(
                      fontFamily: _fontFamily, fontSize: fontSize + 6)),
              Text('${info.nameTranslation} · ${info.ayahCount} ayahs'),
              if (widget.surah != 1 && widget.surah != 9)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: _fontFamily, fontSize: fontSize)),
                ),
              const Divider(),
            ],
          );
        }
        final idx = i - 1;
        final a = _ayahs![idx];
        final memorized = a.numberInSurah <= p.memorizedAyahs;
        final playing = _playingIndex == idx;
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: playing
                ? Theme.of(context).colorScheme.primaryContainer
                : (memorized
                    ? Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.06)
                    : null),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (isIndoPak && a.rukuStart)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: Theme.of(context).colorScheme.primary),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('ع  رکوع',
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              Text(
                '${a.text}  ۝${_toArabicNumber(a.numberInSurah)}',
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: _fontFamily,
                  fontSize: fontSize,
                  height: 2.0,
                ),
              ),
              ..._translationLines(a.numberInSurah),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (memorized)
                    Icon(Icons.check_circle,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary),
                  if (context.read<AppState>().settings.activeTafsirId != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Tafsir',
                      icon: const Icon(Icons.article_outlined),
                      onPressed: () => showTafsirSheet(
                        context,
                        tafsirId:
                            context.read<AppState>().settings.activeTafsirId!,
                        surah: widget.surah,
                        ayah: a.numberInSurah,
                      ),
                    ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(playing && _audio.isPlaying
                        ? Icons.pause_circle
                        : Icons.play_circle_outline),
                    onPressed: () => _audio.playUrl(a.audioUrl),
                  ),
                  TextButton(
                    onPressed: () => context
                        .read<AppState>()
                        .setMemorizedAyahs(widget.surah, a.numberInSurah),
                    child: const Text('Memorized up to here'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
      ),
    );
  }

  Widget _bottomBar(AppState state, SurahInfo info, SurahProgress p) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.playlist_play),
                label: const Text('Play surah'),
                onPressed: () =>
                    _audio.playPlaylist(_ayahs!.map((a) => a.audioUrl).toList()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.add_task),
                label: const Text('Add to revision'),
                onPressed: () => _addRevision(state, info, p),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addRevision(AppState state, SurahInfo info, SurahProgress p) {
    final to = p.memorizedAyahs > 0 ? p.memorizedAyahs : info.ayahCount;
    RevisionType type = RevisionType.sabaq;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add ${info.nameEnglish} 1–$to to revision',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ...RevisionType.values.map((t) => RadioListTile<RevisionType>(
                    value: t,
                    groupValue: type,
                    title: Text(t.label),
                    onChanged: (v) => setSheet(() => type = v!),
                  )),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () {
                  state.addRevision(widget.surah, 1, to, type);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added to revision queue')),
                  );
                },
                child: const Text('Add'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _toArabicNumber(int n) {
    const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            const Text('Could not load the Quran text/audio.',
                textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
