import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/mushaf_service.dart';
import '../services/recite_reveal.dart';
import '../state/app_state.dart';
import '../models/models.dart';
import '../widgets/recite_controls.dart';
import '../widgets/reader_theme.dart';
import 'ayah_actions.dart';

/// Reading mode on a Mushaf page — both share the exact same page layout.
/// Nazra: text is visible to read along. Hifz: text is hidden; recite from
/// memory and tap a line to reveal it.
enum MushafReadMode { nazra, hifz }

/// Renders the standard King Fahd (Madinah) 604-page Mushaf, 15 lines per page,
/// using the per-page QCF v1 glyph fonts. Swipe or tap arrows to turn pages.
class MushafPageScreen extends StatefulWidget {
  final int initialPage; // 1..604
  final String? title;
  final bool startInHifz; // open directly in recite-to-reveal (Hifz) mode
  const MushafPageScreen(
      {super.key, this.initialPage = 1, this.title, this.startInHifz = false});

  @override
  State<MushafPageScreen> createState() => _MushafPageScreenState();
}

class _MushafPageScreenState extends State<MushafPageScreen> {
  late final PageController _controller;
  late int _page;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage.clamp(1, MushafService.totalPages);
    // PageView index is 0-based; Mushaf pages are turned right-to-left.
    _controller = PageController(initialPage: _page - 1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  late MushafReadMode _mode =
      widget.startInHifz ? MushafReadMode.hifz : MushafReadMode.nazra;

  @override
  Widget build(BuildContext context) {
    ReciteRevealController.useQuranEngine =
        context.read<AppState>().settings.useQuranAsr;
    final hifz = _mode == MushafReadMode.hifz;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? 'Mushaf · page $_page'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Reader theme',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () {
              final state = context.read<AppState>();
              showReaderThemeSheet(
                context,
                current: state.settings.readerTheme,
                onChanged: (v) {
                  state.updateSettings(state.settings..readerTheme = v);
                  setState(() {});
                },
              );
            },
          ),
        ],
        bottom: _modeBar(),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl, // pages advance right-to-left
        child: PageView.builder(
          controller: _controller,
          itemCount: MushafService.totalPages,
          onPageChanged: (i) => setState(() => _page = i + 1),
          itemBuilder: (_, i) => _MushafPageView(page: i + 1, hifz: hifz),
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              tooltip: 'Next page',
              onPressed: _page < MushafService.totalPages
                  ? () => _controller.nextPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      )
                  : null,
            ),
            Text('Page $_page / ${MushafService.totalPages}',
                style: Theme.of(context).textTheme.labelLarge),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Previous page',
              onPressed: _page > 1
                  ? () => _controller.previousPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _modeBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(52),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 2),
        child: SegmentedButton<MushafReadMode>(
          segments: const [
            ButtonSegment(
              value: MushafReadMode.nazra,
              label: Text('Nazra'),
              icon: Icon(Icons.menu_book, size: 18),
            ),
            ButtonSegment(
              value: MushafReadMode.hifz,
              label: Text('Hifz'),
              icon: Icon(Icons.visibility_off, size: 18),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
          showSelectedIcon: false,
        ),
      ),
    );
  }
}

class _MushafPageView extends StatefulWidget {
  final int page;
  final bool hifz;
  const _MushafPageView({required this.page, this.hifz = false});

  @override
  State<_MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<_MushafPageView>
    with AutomaticKeepAliveClientMixin {
  late Future<MushafPage> _future;
  final _recite = ReciteRevealController();
  bool _wordsSet = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = mushafService.loadPage(widget.page);
    _recite.addListener(_onRecite);
  }

  void _onRecite() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _recite.removeListener(_onRecite);
    _recite.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_MushafPageView old) {
    super.didUpdateWidget(old);
    // Leaving Hifz mode (or re-entering) starts with everything hidden again.
    if (old.hifz != widget.hifz) {
      _recite.stop();
      _recite.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<MushafPage>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off, size: 40),
                  const SizedBox(height: 12),
                  Text(
                    'Could not load page ${widget.page}.\n${snap.error}',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: () => setState(() {
                      _future = mushafService.loadPage(widget.page);
                    }),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        return _buildPage(context, snap.data!);
      },
    );
  }

  /// Count of matchable (recitable) words before each line, so each word gets
  /// a global match index the recite controller can reveal in order.
  List<int> _matchStarts(MushafPage mp) {
    final starts = <int>[];
    var running = 0;
    for (final line in mp.lines) {
      starts.add(running);
      if (line.type == 'ayah') {
        for (final w in line.words) {
          if (!w.isEnd && w.text.trim().isNotEmpty) running++;
        }
      }
    }
    return starts;
  }

  List<String> _matchWords(MushafPage mp) {
    final out = <String>[];
    for (final line in mp.lines) {
      if (line.type != 'ayah') continue;
      for (final w in line.words) {
        if (!w.isEnd && w.text.trim().isNotEmpty) out.add(w.text);
      }
    }
    return out;
  }

  Widget _buildPage(BuildContext context, MushafPage mp) {
    // Register the page's recitable words once (keeps reveal progress stable).
    if (!_wordsSet) {
      _wordsSet = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _recite.setWords(_matchWords(mp));
      });
    }
    final starts = _matchStarts(mp);
    final pal = readerPalette(context, context.read<AppState>().settings.readerTheme);
    return LayoutBuilder(builder: (context, c) {
      // 15 text lines + a little chrome; size glyphs to fill the height.
      final barSpace = widget.hifz ? 56.0 : 0.0;
      final lineHeight = (c.maxHeight - 24 - barSpace) / 15;
      final fontSize = lineHeight * 0.62;
      final cs = Theme.of(context).colorScheme;
      return Container(
        color: pal.bg,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final entry in mp.lines.asMap().entries)
                    SizedBox(
                      height: lineHeight,
                      child: _line(context, mp, entry.value, entry.key,
                          starts[entry.key], fontSize, cs, pal),
                    ),
                ],
              ),
            ),
            if (widget.hifz)
              ReciteControls(
                controller: _recite,
                onReset: () => _recite.reset(),
              ),
          ],
        ),
      );
    });
  }

  Widget _line(BuildContext context, MushafPage mp, MushafLine line, int index,
      int matchStart, double fontSize, ColorScheme cs, ReaderPalette pal) {
    if (line.type == 'surah_name') {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            border: Border.all(color: cs.outlineVariant),
            borderRadius: BorderRadius.circular(8),
            color: cs.primaryContainer.withValues(alpha: .4),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Text(
            line.centeredText ?? '',
            style: TextStyle(
                fontSize: fontSize * 0.75,
                fontWeight: FontWeight.w600,
                color: cs.onPrimaryContainer),
          ),
        ),
      );
    }
    if (line.type == 'basmallah') {
      return Center(
        child: Text(
          line.centeredText ?? '',
          style: TextStyle(fontSize: fontSize * 0.8, color: pal.ink),
        ),
      );
    }
    // Nazra: the whole line is visible; each word taps to its ayah actions.
    if (!widget.hifz) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.rtl,
          children: [
            for (final w in line.words) ...[
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: w.surah > 0 && w.ayah > 0
                    ? () => showAyahActionsSheet(context,
                        surah: w.surah, ayah: w.ayah)
                    : null,
                child: Text(
                  w.glyph,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: mp.fontFamily,
                      fontSize: fontSize,
                      height: 1.0,
                      color: pal.ink),
                ),
              ),
              SizedBox(width: fontSize * 0.12),
            ],
          ],
        ),
      );
    }

    // Hifz: reveal word-by-word as the user recites. Each recitable word shows
    // once the controller has reached it; ayah-number markers reveal with the
    // word before them. A faint baseline keeps the line's place while hidden.
    var matchCounter = matchStart;
    final children = <Widget>[];
    for (final w in line.words) {
      final isMatch = !w.isEnd && w.text.trim().isNotEmpty;
      final Color color;
      if (isMatch) {
        if (_recite.isRevealed(matchCounter)) {
          color = pal.ink;
        } else if (_recite.isWrong(matchCounter)) {
          // Recited incorrectly here — reveal the expected word in red.
          color = Colors.red.shade700;
        } else {
          color = Colors.transparent;
        }
        matchCounter++;
      } else if (w.isEnd) {
        // Ayah stop sign / number: always visible so each ayah's place (and the
        // end marker) stays anchored on the page even while its words are hidden.
        color = pal.ink;
      } else {
        // Spacer: show once the words before it are revealed.
        color = matchCounter <= _recite.revealedCount
            ? pal.ink
            : Colors.transparent;
      }
      children.add(GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: w.surah > 0 && w.ayah > 0
            ? () => showAyahActionsSheet(context,
                surah: w.surah, ayah: w.ayah)
            : null,
        child: Text(
          w.glyph,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: mp.fontFamily,
            fontSize: fontSize,
            height: 1.0,
            color: color,
          ),
        ),
      ));
      children.add(SizedBox(width: fontSize * 0.12));
    }
    final anyHidden = matchStart < _recite.total &&
        matchCounter > _recite.revealedCount;
    return Stack(
      alignment: Alignment.center,
      children: [
        if (anyHidden)
          Positioned(
            left: 12,
            right: 12,
            bottom: fontSize * 0.1,
            child: Divider(height: 1, color: pal.faint),
          ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.rtl,
            children: children,
          ),
        ),
      ],
    );
  }
}
