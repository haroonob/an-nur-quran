import 'package:flutter/material.dart';

import '../services/content_service.dart';
import '../services/tts_service.dart';

/// Opens the tafsir for an ayah in a draggable bottom sheet.
Future<void> showTafsirSheet(
  BuildContext context, {
  required int tafsirId,
  required int surah,
  required int ayah,
}) {
  final tf = tafsirById(tafsirId);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (ctx, controller) => _TafsirBody(
        controller: controller,
        tafsirId: tafsirId,
        surah: surah,
        ayah: ayah,
        rtl: tf?.rtl ?? false,
        title: tf?.name ?? 'Tafsir',
        language: tf?.language ?? 'English',
      ),
    ),
  );
}

class _TafsirBody extends StatefulWidget {
  final ScrollController controller;
  final int tafsirId, surah, ayah;
  final bool rtl;
  final String title;
  final String language;
  const _TafsirBody({
    required this.controller,
    required this.tafsirId,
    required this.surah,
    required this.ayah,
    required this.rtl,
    required this.title,
    required this.language,
  });

  @override
  State<_TafsirBody> createState() => _TafsirBodyState();
}

class _TafsirBodyState extends State<_TafsirBody> {
  String? _text;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final html = await ContentService.instance
          .tafsirForAyah(widget.tafsirId, widget.surah, widget.ayah);
      if (mounted) setState(() => _text = _stripHtml(html));
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView(
        controller: widget.controller,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${widget.title} — ${widget.surah}:${widget.ayah}',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
              ),
              IconButton(
                tooltip: 'Listen (${widget.language})',
                icon: const Icon(Icons.volume_up),
                onPressed: (_text == null || _text!.isEmpty)
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await TtsService.instance
                            .speak(_text!, language: widget.language);
                        if (!ok) {
                          messenger.showSnackBar(SnackBar(
                              content: Text(
                                  'No ${widget.language} text-to-speech voice '
                                  'on this device.')));
                        }
                      },
              ),
              IconButton(
                tooltip: 'Stop',
                icon: const Icon(Icons.stop),
                onPressed: () => TtsService.instance.stop(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_error != null)
            Text('Could not load tafsir.\n$_error',
                style: const TextStyle(color: Colors.redAccent))
          else if (_text == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            SelectableText(
              _text!.isEmpty ? 'No tafsir available for this ayah.' : _text!,
              textDirection:
                  widget.rtl ? TextDirection.rtl : TextDirection.ltr,
              style: TextStyle(fontSize: widget.rtl ? 18 : 15, height: 1.6),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Minimal HTML → text: drop tags, insert line breaks for block elements,
/// decode a few common entities. Avoids an extra package dependency.
String _stripHtml(String html) {
  var s = html;
  s = s.replaceAll(RegExp(r'<\s*br\s*/?>', caseSensitive: false), '\n');
  s = s.replaceAll(
      RegExp(r'</\s*(p|div|h[1-6]|li|tr)\s*>', caseSensitive: false), '\n\n');
  s = s.replaceAll(RegExp(r'<[^>]+>'), '');
  s = s
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&rsquo;', "'")
      .replaceAll('&lsquo;', "'")
      .replaceAll('&ldquo;', '"')
      .replaceAll('&rdquo;', '"');
  s = s.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return s.trim();
}
