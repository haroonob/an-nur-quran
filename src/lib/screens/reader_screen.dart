import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';
import '../data/audio_translation.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../services/audio_service.dart';
import '../services/font_service.dart';
import '../services/tts_service.dart';
import 'memorize_screen.dart';
import 'recite_launcher.dart';
import 'mushaf_page_screen.dart';
import 'taj_mushaf_screen.dart';
import '../services/mushaf_service.dart';
import '../services/content_service.dart';
import '../widgets/responsive.dart';
import 'tafsir_sheet.dart';

class ReaderScreen extends StatefulWidget {
  final int surah;

  /// Optional ayah to scroll to and briefly highlight (from search / continue).
  final int? initialAyah;
  const ReaderScreen({super.key, required this.surah, this.initialAyah});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _api = QuranApi();
  final _audio = AudioService();
  final _itemScroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  List<Ayah>? _ayahs;
  String? _error;
  String? _fontFamily;
  int? _playingIndex;
  int? _highlightAyah; // briefly highlighted after a jump
  // editionId -> ayah-ordered translation lines, for active downloaded packs.
  final Map<String, List<String>> _translations = {};

  @override
  void initState() {
    super.initState();
    _highlightAyah = widget.initialAyah;
    _load();
    _audio.currentIndexStream.listen((i) {
      if (mounted) setState(() => _playingIndex = i);
    });
    // Remember the top-most visible ayah for "Continue from last time".
    _positions.itemPositions.addListener(_rememberPosition);
  }

  void _rememberPosition() {
    final pos = _positions.itemPositions.value;
    if (pos.isEmpty || _ayahs == null) return;
    final top = pos
        .where((p) => p.itemTrailingEdge > 0)
        .fold<int>(1 << 30, (m, p) => p.index < m ? p.index : m);
    // index 0 is the surah header; ayah indices start at 1.
    if (top >= 1 && top <= _ayahs!.length) {
      context.read<AppState>().setLastRead(widget.surah, top);
    }
  }

  Future<void> _load() async {
    final settings = context.read<AppState>().settings;
    _audio.setSpeed(settings.playbackSpeed);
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
      if (mounted) {
        setState(() => _ayahs = ayahs);
        _scrollToInitial();
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  void _scrollToInitial() {
    final target = widget.initialAyah;
    if (target == null || _ayahs == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_itemScroll.isAttached) return;
      _itemScroll.scrollTo(
        index: target.clamp(1, _ayahs!.length),
        duration: const Duration(milliseconds: 500),
        alignment: 0.1,
      );
      // Clear the highlight after a moment.
      Future.delayed(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _highlightAyah = null);
      });
    });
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

  Future<void> _editNote(int ayah) async {
    final state = context.read<AppState>();
    final existing = state.noteFor(widget.surah, ayah)?.text ?? '';
    final controller = TextEditingController(text: existing);
    final info = surahByNumber(widget.surah);
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Note · ${info.nameEnglish} $ayah',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Write a note on this ayah',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (existing.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      state.setNote(widget.surah, ayah, '');
                      Navigator.pop(ctx);
                    },
                    child: const Text('Delete'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    state.setNote(widget.surah, ayah, controller.text.trim());
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _positions.itemPositions.removeListener(_rememberPosition);
    TtsService.instance.stop();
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
            tooltip: 'Play / tafsir a range',
            icon: const Icon(Icons.queue_music),
            onPressed: _ayahs == null ? null : _showRangeTools,
          ),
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
            tooltip: 'Memorize (hide & recite on the Mushaf)',
            icon: const Icon(Icons.psychology_alt),
            onPressed: () => openMushafHifz(context, widget.surah,
                title: '${surahByNumber(widget.surah).nameEnglish} · Hifz'),
          ),
          IconButton(
            tooltip: 'Voice check (word-by-word)',
            icon: const Icon(Icons.mic_none),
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
      child: ScrollablePositionedList.builder(
      itemScrollController: _itemScroll,
      itemPositionsListener: _positions,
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
        final state = context.watch<AppState>();
        final memorized = a.numberInSurah <= p.memorizedAyahs;
        final playing = _playingIndex == idx;
        final highlighted = _highlightAyah == a.numberInSurah;
        return InkWell(
          onTap: () => _showAyahActions(a, memorized),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: highlighted
                ? Theme.of(context).colorScheme.tertiaryContainer
                : (playing
                    ? Theme.of(context).colorScheme.primaryContainer
                    : (memorized
                        ? Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.06)
                        : null)),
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
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Bookmark',
                    icon: Icon(
                      state.isBookmarked(widget.surah, a.numberInSurah)
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      color: state.isBookmarked(widget.surah, a.numberInSurah)
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    onPressed: () => context
                        .read<AppState>()
                        .toggleBookmark(widget.surah, a.numberInSurah),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Note',
                    icon: Icon(
                      (state.noteFor(widget.surah, a.numberInSurah)?.text ?? '')
                              .trim()
                              .isNotEmpty
                          ? Icons.sticky_note_2
                          : Icons.note_add_outlined,
                    ),
                    onPressed: () => _editNote(a.numberInSurah),
                  ),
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
          ),
        );
      },
      ),
    );
  }

  // ---- Range tools: play / tafsir a span of ayahs ------------------------

  /// First ayah of each ruku in this surah → used for ruku-by-ruku selection.
  List<({int ruku, int from, int to})> _rukuRanges() {
    final out = <({int ruku, int from, int to})>[];
    if (_ayahs == null) return out;
    int? start;
    int? curRuku;
    for (final a in _ayahs!) {
      if (start == null || a.rukuStart) {
        if (start != null && curRuku != null) {
          out.add((ruku: curRuku, from: start, to: a.numberInSurah - 1));
        }
        start = a.numberInSurah;
        curRuku = a.ruku;
      }
    }
    if (start != null && curRuku != null) {
      out.add((ruku: curRuku, from: start, to: _ayahs!.last.numberInSurah));
    }
    return out;
  }

  void _showRangeTools() {
    final n = _ayahs!.length;
    int from = 1;
    int to = n;
    final messenger = ScaffoldMessenger.of(context);
    final settings = context.read<AppState>().settings;
    final tafsirId = settings.activeTafsirId;
    final tafsirLang =
        tafsirId == null ? null : (tafsirById(tafsirId)?.language ?? 'English');
    final rukus = _rukuRanges();
    // The first active translation that has a recorded audio edition.
    AudioTranslationEdition? audioTr;
    String? audioTrLang;
    for (final id in settings.activeTranslations) {
      final ed = translationById(id);
      final at = ed == null ? null : audioTranslationFor(ed.language);
      if (at != null) {
        audioTr = at;
        audioTrLang = ed!.language;
        break;
      }
    }
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 4,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Play a range',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('From ayah'),
                  const SizedBox(width: 10),
                  DropdownButton<int>(
                    value: from,
                    items: [
                      for (int i = 1; i <= n; i++)
                        DropdownMenuItem(value: i, child: Text('$i')),
                    ],
                    onChanged: (v) => setSheet(() {
                      from = v!;
                      if (to < from) to = from;
                    }),
                  ),
                  const SizedBox(width: 20),
                  const Text('to'),
                  const SizedBox(width: 10),
                  DropdownButton<int>(
                    value: to,
                    items: [
                      for (int i = from; i <= n; i++)
                        DropdownMenuItem(value: i, child: Text('$i')),
                    ],
                    onChanged: (v) => setSheet(() => to = v!),
                  ),
                ],
              ),
              if (rukus.length > 1) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Ruku'),
                    const SizedBox(width: 10),
                    DropdownButton<int>(
                      hint: const Text('Pick a ruku'),
                      value: null,
                      items: [
                        for (int r = 0; r < rukus.length; r++)
                          DropdownMenuItem(
                            value: r,
                            child: Text(
                                'Ruku ${r + 1}  (${rukus[r].from}–${rukus[r].to})'),
                          ),
                      ],
                      onChanged: (r) => setSheet(() {
                        from = rukus[r!].from;
                        to = rukus[r].to;
                      }),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              FilledButton.icon(
                icon: const Icon(Icons.playlist_play),
                label: const Text('Play recitation'),
                onPressed: () {
                  final urls = [
                    for (int i = from - 1; i <= to - 1; i++) _ayahs![i].audioUrl
                  ];
                  _audio.playPlaylist(urls);
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.headset),
                label: Text(audioTr == null
                    ? 'Play recited translation (none for your language)'
                    : 'Play recited translation ($audioTrLang · ${audioTr.reciter})'),
                onPressed: audioTr == null
                    ? null
                    : () async {
                        Navigator.pop(ctx);
                        try {
                          final urls = await _api.getAudioUrls(
                              widget.surah, audioTr!.edition);
                          final sel = [
                            for (int i = from - 1;
                                i <= to - 1 && i < urls.length;
                                i++)
                              urls[i]
                          ]..removeWhere((u) => u.isEmpty);
                          if (sel.isEmpty) {
                            messenger.showSnackBar(const SnackBar(
                                content:
                                    Text('Recited translation unavailable.')));
                          } else {
                            _audio.playPlaylist(sel);
                          }
                        } catch (_) {
                          messenger.showSnackBar(const SnackBar(
                              content:
                                  Text('Recited translation unavailable.')));
                        }
                      },
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.record_voice_over),
                label: Text(tafsirId == null
                    ? 'Play tafsir (pick one in Understand)'
                    : 'Play tafsir aloud ($tafsirLang)'),
                onPressed: tafsirId == null
                    ? null
                    : () {
                        Navigator.pop(ctx);
                        _speakTafsirRange(
                            tafsirId, tafsirLang!, from, to, messenger);
                      },
              ),
              const SizedBox(height: 4),
              Text(
                'Spoken tafsir uses your device\'s text-to-speech voice for '
                'the tafsir\'s language.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _speakTafsirRange(int tafsirId, String language, int from,
      int to, ScaffoldMessengerState messenger) async {
    messenger.showSnackBar(SnackBar(
        content: Text('Reading tafsir for ayah $from–$to…'),
        duration: const Duration(seconds: 2)));
    for (int ayah = from; ayah <= to; ayah++) {
      if (!mounted) return;
      try {
        final html = await ContentService.instance
            .tafsirForAyah(tafsirId, widget.surah, ayah);
        final text = _stripHtml(html);
        if (text.trim().isEmpty) continue;
        final ok = await TtsService.instance
            .speak('Ayah $ayah. $text', language: language);
        if (!ok) {
          messenger.showSnackBar(SnackBar(
              content: Text('No $language voice installed on this device.')));
          return;
        }
      } catch (_) {/* skip an ayah that fails to load */}
    }
  }

  String _stripHtml(String s) =>
      s.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  // ---- Per-ayah action popup ---------------------------------------------

  void _showAyahActions(Ayah a, bool memorized) {
    final state = context.read<AppState>();
    final info = surahByNumber(widget.surah);
    final tafsirId = state.settings.activeTafsirId;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final bookmarked = state.isBookmarked(widget.surah, a.numberInSurah);
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text('${info.nameEnglish} · Ayah ${a.numberInSurah}',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ),
                ListTile(
                  leading: Icon(
                      bookmarked ? Icons.bookmark : Icons.bookmark_border),
                  title: Text(bookmarked ? 'Remove bookmark' : 'Bookmark'),
                  onTap: () {
                    state.toggleBookmark(widget.surah, a.numberInSurah);
                    setSheet(() {});
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.play_circle_outline),
                  title: const Text('Play recitation'),
                  onTap: () {
                    _audio.playUrl(a.audioUrl);
                    Navigator.pop(ctx);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.translate),
                  title: const Text('Show translation'),
                  subtitle: const Text('Read it, or hear it in your language'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showTranslationPopup(a.numberInSurah);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.article_outlined),
                  title: const Text('Show tafsir'),
                  enabled: tafsirId != null,
                  subtitle: tafsirId == null
                      ? const Text('Pick a tafsir in the Understand tab')
                      : null,
                  onTap: tafsirId == null
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          showTafsirSheet(context,
                              tafsirId: tafsirId,
                              surah: widget.surah,
                              ayah: a.numberInSurah);
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.ondemand_video),
                  title: const Text('Dr. Israr Ahmed tafsir'),
                  subtitle: const Text('Bayan-ul-Quran, ruku-by-ruku (YouTube)'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openIsrarTafsir(
                        a.numberInSurah, ScaffoldMessenger.of(context));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.note_add_outlined),
                  title: const Text('Note'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _editNote(a.numberInSurah);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: const Text('Memorized up to here'),
                  onTap: () {
                    state.setMemorizedAyahs(widget.surah, a.numberInSurah);
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showTranslationPopup(int ayahNumber) async {
    final state = context.read<AppState>();
    final ids = state.settings.activeTranslations;
    final messenger = ScaffoldMessenger.of(context);
    // Gather text for every active & downloaded translation.
    final entries = <({TranslationEdition ed, String text})>[];
    for (final id in ids) {
      final ed = translationById(id);
      if (ed == null) continue;
      final text =
          await ContentService.instance.translationForAyah(id, widget.surah, ayahNumber);
      if (text != null) entries.add((ed: ed, text: text));
    }
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Translation · ${surahByNumber(widget.surah).nameEnglish} '
            '$ayahNumber'),
        content: entries.isEmpty
            ? const Text(
                'No translation is active yet. Download and select one in the '
                'Understand tab.')
            : SizedBox(
                width: double.maxFinite,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final e in entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: e.ed.rtl
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text('${e.ed.name} · ${e.ed.language}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Theme.of(ctx)
                                              .colorScheme
                                              .primary)),
                                ),
                                if (audioTranslationFor(e.ed.language) != null)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip:
                                        'Play recited translation — ${audioTranslationFor(e.ed.language)!.reciter}',
                                    icon: const Icon(Icons.headset),
                                    onPressed: () => _playRecordedTranslation(
                                        ayahNumber,
                                        audioTranslationFor(e.ed.language)!
                                            .edition,
                                        messenger),
                                  ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Read aloud (device voice)',
                                  icon: const Icon(Icons.volume_up),
                                  onPressed: () => _speak(
                                      e.text, e.ed.language, messenger),
                                ),
                              ],
                            ),
                            Text(e.text,
                                textDirection: e.ed.rtl
                                    ? TextDirection.rtl
                                    : TextDirection.ltr,
                                style: TextStyle(
                                    fontSize: e.ed.rtl ? 18 : 15, height: 1.5)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
        actions: [
          TextButton(
            onPressed: () => TtsService.instance.stop(),
            child: const Text('Stop audio'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _playRecordedTranslation(
      int ayah, String edition, ScaffoldMessengerState messenger) async {
    try {
      final urls = await _api.getAudioUrls(widget.surah, edition);
      if (ayah - 1 < urls.length && urls[ayah - 1].isNotEmpty) {
        _audio.playUrl(urls[ayah - 1]);
        return;
      }
    } catch (_) {}
    messenger.showSnackBar(
        const SnackBar(content: Text('Recited translation unavailable.')));
  }

  Future<void> _openIsrarTafsir(
      int ayah, ScaffoldMessengerState messenger) async {
    final name = surahByNumber(widget.surah).nameEnglish;
    final q = Uri.encodeComponent(
        'Dr Israr Ahmed Bayan ul Quran $name ayat $ayah');
    final uri = Uri.parse('https://www.youtube.com/results?search_query=$q');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not open YouTube.')));
    }
  }

  Future<void> _speak(
      String text, String language, ScaffoldMessengerState messenger) async {
    final ok = await TtsService.instance.speak(text, language: language);
    if (!ok) {
      messenger.showSnackBar(SnackBar(
          content: Text('No $language text-to-speech voice on this device. '
              'Install it in your phone\'s language settings.')));
    }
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
