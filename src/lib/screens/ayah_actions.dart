import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/audio_translation.dart';
import '../data/quran_data.dart';
import '../services/audio_service.dart';
import '../services/content_service.dart';
import '../services/quran_api.dart';
import '../services/tts_service.dart';
import '../state/app_state.dart';
import 'tafsir_sheet.dart';

/// A shared per-ayah action sheet (bookmark / play / translation / tafsir /
/// note / memorized) that any screen can open for a given (surah, ayah) — used
/// by the plain reader and by both Mushaf page views so every ayah is tappable.
///
/// [audio] lets a caller reuse its own AudioService (so playback stops when the
/// screen is left); if null a short-lived one is created for the tap.
Future<void> showAyahActionsSheet(
  BuildContext context, {
  required int surah,
  required int ayah,
  AudioService? audio,
}) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => _AyahActions(surah: surah, ayah: ayah, audio: audio),
  );
}

class _AyahActions extends StatefulWidget {
  final int surah;
  final int ayah;
  final AudioService? audio;
  const _AyahActions({required this.surah, required this.ayah, this.audio});

  @override
  State<_AyahActions> createState() => _AyahActionsState();
}

class _AyahActionsState extends State<_AyahActions> {
  AudioService? _owned;
  AudioService get _audio => widget.audio ?? (_owned ??= AudioService());

  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  Future<String?> _audioUrl() async {
    final settings = context.read<AppState>().settings;
    try {
      final ayahs = await QuranApi().getSurah(widget.surah,
          edition: kReciters[settings.reciterIndex].edition);
      if (widget.ayah - 1 < ayahs.length) return ayahs[widget.ayah - 1].audioUrl;
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final info = surahByNumber(widget.surah);
    final tafsirId = state.settings.activeTafsirId;
    final bookmarked = state.isBookmarked(widget.surah, widget.ayah);
    final messenger = ScaffoldMessenger.of(context);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('${info.nameEnglish} · Ayah ${widget.ayah}',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading:
                Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border),
            title: Text(bookmarked ? 'Remove bookmark' : 'Bookmark'),
            onTap: () => state.toggleBookmark(widget.surah, widget.ayah),
          ),
          ListTile(
            leading: const Icon(Icons.play_circle_outline),
            title: const Text('Play recitation'),
            onTap: () async {
              final url = await _audioUrl();
              if (url != null && url.isNotEmpty) {
                _audio.playUrl(url);
              } else {
                messenger.showSnackBar(
                    const SnackBar(content: Text('Could not load audio.')));
              }
              if (mounted) Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.translate),
            title: const Text('Show translation'),
            subtitle: const Text('Read it, or hear it in your language'),
            onTap: () {
              Navigator.pop(context);
              _showTranslationPopup();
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
                    Navigator.pop(context);
                    showTafsirSheet(context,
                        tafsirId: tafsirId,
                        surah: widget.surah,
                        ayah: widget.ayah);
                  },
          ),
          ListTile(
            leading: const Icon(Icons.ondemand_video),
            title: const Text('Dr. Israr Ahmed tafsir'),
            subtitle: const Text('Bayan-ul-Quran, ruku-by-ruku (YouTube)'),
            onTap: () {
              Navigator.pop(context);
              _openIsrarTafsir(messenger);
            },
          ),
          ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: const Text('Memorized up to here'),
            onTap: () {
              state.setMemorizedAyahs(widget.surah, widget.ayah);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _playRecordedTranslation(
      String edition, ScaffoldMessengerState messenger) async {
    try {
      final urls = await QuranApi().getAudioUrls(widget.surah, edition);
      if (widget.ayah - 1 < urls.length &&
          urls[widget.ayah - 1].isNotEmpty) {
        _audio.playUrl(urls[widget.ayah - 1]);
        return;
      }
    } catch (_) {}
    messenger.showSnackBar(
        const SnackBar(content: Text('Recited translation unavailable.')));
  }

  Future<void> _openIsrarTafsir(ScaffoldMessengerState messenger) async {
    final name = surahByNumber(widget.surah).nameEnglish;
    // Bayan-ul-Quran lectures are organised ruku-by-ruku; searching with the
    // surah + ayah lands on the lecture covering that ruku.
    final q = Uri.encodeComponent(
        'Dr Israr Ahmed Bayan ul Quran $name ayat ${widget.ayah}');
    final uri = Uri.parse('https://www.youtube.com/results?search_query=$q');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not open YouTube.')));
    }
  }

  Future<void> _showTranslationPopup() async {
    final state = context.read<AppState>();
    final ids = state.settings.activeTranslations;
    final messenger = ScaffoldMessenger.of(context);
    final entries = <({TranslationEdition ed, String text})>[];
    for (final id in ids) {
      final ed = translationById(id);
      if (ed == null) continue;
      final text = await ContentService.instance
          .translationForAyah(id, widget.surah, widget.ayah);
      if (text != null) entries.add((ed: ed, text: text));
    }
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
            'Translation · ${surahByNumber(widget.surah).nameEnglish} ${widget.ayah}'),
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
                                        audioTranslationFor(e.ed.language)!
                                            .edition,
                                        messenger),
                                  ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Read aloud (device voice)',
                                  icon: const Icon(Icons.volume_up),
                                  onPressed: () async {
                                    final ok = await TtsService.instance
                                        .speak(e.text, language: e.ed.language);
                                    if (!ok) {
                                      messenger.showSnackBar(SnackBar(
                                          content: Text(
                                              'No ${e.ed.language} voice on this device.')));
                                    }
                                  },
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
}
