import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../services/taj_mushaf_service.dart';
import '../services/recite_reveal.dart';
import '../state/app_state.dart';
import '../models/models.dart';
import '../widgets/recite_controls.dart';
import '../widgets/reader_theme.dart';
import 'mushaf_page_screen.dart' show MushafReadMode;
import 'ayah_actions.dart';

/// Taj Company Indo-Pak 16-line Mushaf page view. Data + font download on
/// demand the first time, then render fully offline.
class TajMushafScreen extends StatefulWidget {
  final int initialPage;
  final int? initialSurah; // if set, jump to this surah's first page
  final String? title;
  final bool startInHifz; // open directly in recite-to-reveal (Hifz) mode
  const TajMushafScreen(
      {super.key,
      this.initialPage = 1,
      this.initialSurah,
      this.title,
      this.startInHifz = false});

  @override
  State<TajMushafScreen> createState() => _TajMushafScreenState();
}

class _TajMushafScreenState extends State<TajMushafScreen> {
  PageController? _controller;
  late int _page;
  bool _loading = true;
  String? _error;
  double _progress = 0;
  late MushafReadMode _mode =
      widget.startInHifz ? MushafReadMode.hifz : MushafReadMode.nazra;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage;
    _prepare();
  }

  Future<void> _prepare() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final ok = await tajMushafService.init(
      onProgress: (v) {
        if (mounted) setState(() => _progress = v);
      },
    );
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _loading = false;
        _error = 'Could not download the Taj 16-line data pack.\n'
            'Check your connection and try again.';
      });
      return;
    }
    if (widget.initialSurah != null) {
      try {
        _page = await tajMushafService.firstPageOfSurah(widget.initialSurah!);
      } catch (_) {/* fall back to initialPage */}
    }
    _page = _page.clamp(1, tajMushafService.totalPages);
    _controller = PageController(initialPage: _page - 1);
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ReciteRevealController.useQuranEngine =
        context.read<AppState>().settings.useQuranAsr;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? 'Taj 16-line · page $_page'),
        centerTitle: true,
        actions: [
          if (!_loading && _error == null)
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
        bottom: (_loading || _error != null) ? null : _modeBar(),
      ),
      body: _loading
          ? _loadingView()
          : _error != null
              ? _errorView()
              : Directionality(
                  textDirection: TextDirection.rtl,
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: tajMushafService.totalPages,
                    onPageChanged: (i) => setState(() => _page = i + 1),
                    itemBuilder: (_, i) => _TajPageView(
                        page: i + 1, hifz: _mode == MushafReadMode.hifz),
                  ),
                ),
      bottomNavigationBar: (_loading || _error != null)
          ? null
          : BottomAppBar(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Next page',
                    onPressed: _page < tajMushafService.totalPages
                        ? () => _controller?.nextPage(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                            )
                        : null,
                  ),
                  Text('Page $_page / ${tajMushafService.totalPages}',
                      style: Theme.of(context).textTheme.labelLarge),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Previous page',
                    onPressed: _page > 1
                        ? () => _controller?.previousPage(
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

  Widget _loadingView() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book, size: 40),
            const SizedBox(height: 16),
            const Text('Preparing Taj 16-line Mushaf…'),
            const SizedBox(height: 16),
            SizedBox(
              width: 180,
              child: LinearProgressIndicator(
                  value: _progress == 0 ? null : _progress),
            ),
            const SizedBox(height: 8),
            const Text('One-time ~2.8 MB download',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      );

  Widget _errorView() => Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, size: 40),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.tonal(
                  onPressed: _prepare, child: const Text('Retry')),
            ],
          ),
        ),
      );
}

class _TajPageView extends StatefulWidget {
  final int page;
  final bool hifz;
  const _TajPageView({required this.page, this.hifz = false});

  @override
  State<_TajPageView> createState() => _TajPageViewState();
}

class _TajPageViewState extends State<_TajPageView>
    with AutomaticKeepAliveClientMixin {
  late Future<TajPage> _future;
  final _recite = ReciteRevealController();
  bool _wordsSet = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = tajMushafService.loadPage(widget.page);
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
  void didUpdateWidget(_TajPageView old) {
    super.didUpdateWidget(old);
    if (old.hifz != widget.hifz) {
      _recite.stop();
      _recite.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<TajPage>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text('Page ${widget.page}: ${snap.error}'));
        }
        return _build(context, snap.data!);
      },
    );
  }

  /// A recitable word has at least one Arabic letter. Ayah-end markers (the
  /// verse-number glyphs, e.g. '۟' + a PUA digit) have none, so they are not
  /// matched against speech — they stay visible as anchors instead.
  static bool _isRecitableWord(String w) {
    for (final r in w.runes) {
      if ((r >= 0x0621 && r <= 0x064A) || // Arabic letters
          r == 0x0671 || // alef wasla
          r == 0x06A9 || // keheh
          r == 0x06BE || // heh doachashmee
          r == 0x06C1 || // heh goal
          r == 0x06C3 || // teh marbuta goal
          r == 0x06CC || // farsi yeh
          r == 0x06D2) {
        // yeh barree
        return true;
      }
    }
    return false;
  }

  List<int> _matchStarts(TajPage tp) {
    final starts = <int>[];
    var running = 0;
    for (final line in tp.lines) {
      starts.add(running);
      if (line.type == 'ayah') {
        for (final w in line.words) {
          if (_isRecitableWord(w)) running++;
        }
      }
    }
    return starts;
  }

  List<String> _matchWords(TajPage tp) {
    final out = <String>[];
    for (final line in tp.lines) {
      if (line.type != 'ayah') continue;
      for (final w in line.words) {
        if (_isRecitableWord(w)) out.add(w);
      }
    }
    return out;
  }

  Widget _build(BuildContext context, TajPage tp) {
    final cs = Theme.of(context).colorScheme;
    final pal =
        readerPalette(context, context.read<AppState>().settings.readerTheme);
    if (!_wordsSet) {
      _wordsSet = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _recite.setWords(_matchWords(tp));
      });
    }
    final starts = _matchStarts(tp);
    return LayoutBuilder(builder: (context, c) {
      final barSpace = widget.hifz ? 60.0 : 44.0;
      final lineHeight =
          (c.maxHeight - 10 - barSpace) / TajMushafService.linesPerPage;
      final fontSize = lineHeight * 0.70;
      return Container(
        color: pal.bg,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final entry in tp.lines.asMap().entries)
                    SizedBox(
                      height: lineHeight,
                      child: _line(context, entry.value, entry.key,
                          starts[entry.key], fontSize, cs, pal),
                    ),
                ],
              ),
            ),
            if (widget.hifz)
              ReciteControls(
                  controller: _recite, onReset: () => _recite.reset())
            else
              _verifyBar(context),
            _heardLine(context),
          ],
        ),
      );
    });
  }

  /// Nazra "verify" control: mic that checks recitation against the visible
  /// text, colouring words green (correct) / red (wrong).
  Widget _verifyBar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final listening = _recite.isListening;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FilledButton.tonalIcon(
          onPressed: () => _recite.toggleListen(),
          icon: Icon(listening ? Icons.stop : Icons.mic, size: 18),
          label: Text(listening ? 'Stop' : 'Verify recitation'),
        ),
        if (_recite.heard.isNotEmpty) ...[
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Reset',
            icon: Icon(Icons.refresh, size: 20, color: cs.outline),
            onPressed: () {
              _recite.stop();
              _recite.reset();
            },
          ),
        ],
      ],
    );
  }

  /// Shows what the recogniser heard + which engine is running.
  Widget _heardLine(BuildContext context) {
    if (!_recite.isListening && _recite.heard.isEmpty) {
      return const SizedBox.shrink();
    }
    final cs = Theme.of(context).colorScheme;
    final engine = _recite.usingQuranEngine ? 'Quran engine' : 'device voice';
    final text = _recite.heard.isEmpty
        ? (_recite.isListening ? 'Listening… recite aloud' : '')
        : _recite.heard;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(Icons.hearing, size: 14, color: cs.outline),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 12, color: cs.outline),
            ),
          ),
          const SizedBox(width: 6),
          Text('· $engine',
              style: TextStyle(fontSize: 10, color: cs.outlineVariant)),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, TajLine line, int index, int matchStart,
      double fontSize, ColorScheme cs, ReaderPalette pal) {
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
            line.text,
            style: TextStyle(
              fontFamily: TajMushafService.fontFamily,
              fontSize: fontSize * 0.8,
              color: cs.onPrimaryContainer,
            ),
          ),
        ),
      );
    }
    if (line.type == 'basmallah') {
      return Center(
        child: Text(
          line.text,
          style: TextStyle(
            fontFamily: TajMushafService.fontFamily,
            fontSize: fontSize * 0.85,
            color: pal.ink,
          ),
        ),
      );
    }
    // Nazra: whole line visible; each word taps to its ayah actions.
    if (!widget.hifz) {
      // Fall back to a plain line if we have no per-word refs.
      if (line.words.isEmpty) {
        final text = Text(line.text,
            textDirection: TextDirection.rtl,
            style: TextStyle(
                fontFamily: TajMushafService.fontFamily,
                fontSize: fontSize,
                height: 1.0,
                color: pal.ink));
        final fitted = FittedBox(fit: BoxFit.scaleDown, child: text);
        return line.centered ? Center(child: fitted) : fitted;
      }
      final verifying = _recite.isListening || _recite.heard.isNotEmpty;
      var nazraCounter = matchStart;
      final children = <Widget>[];
      for (var i = 0; i < line.words.length; i++) {
        final w = line.words[i];
        if (w.trim().isEmpty) continue;
        final ref = i < line.refs.length ? line.refs[i] : const [0, 0];
        final isMatch = _isRecitableWord(w);
        Color color = pal.ink;
        if (verifying && isMatch) {
          if (_recite.isCorrect(nazraCounter)) {
            color = Colors.green.shade700;
          } else if (_recite.isWrong(nazraCounter)) {
            color = Colors.red.shade700;
          }
        }
        if (isMatch) nazraCounter++;
        children.add(GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: ref[0] > 0 && ref[1] > 0
              ? () => showAyahActionsSheet(context,
                  surah: ref[0], ayah: ref[1])
              : null,
          child: Text(w,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                  fontFamily: TajMushafService.fontFamily,
                  fontSize: fontSize,
                  height: 1.0,
                  color: color)),
        ));
        children.add(SizedBox(width: fontSize * 0.14));
      }
      final row = FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.rtl,
          children: children,
        ),
      );
      return line.centered ? Center(child: row) : row;
    }

    // Hifz: per-word reveal driven by the recite controller.
    var matchCounter = matchStart;
    final children = <Widget>[];
    for (var i = 0; i < line.words.length; i++) {
      final w = line.words[i];
      if (w.trim().isEmpty) continue;
      final ref = i < line.refs.length ? line.refs[i] : const [0, 0];
      // Ayah-end marker: always visible as an anchor, never matched/flagged.
      if (!_isRecitableWord(w)) {
        children.add(GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: ref[0] > 0 && ref[1] > 0
              ? () => showAyahActionsSheet(context, surah: ref[0], ayah: ref[1])
              : null,
          child: Text(w,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                  fontFamily: TajMushafService.fontFamily,
                  fontSize: fontSize,
                  height: 1.0,
                  color: pal.ink)),
        ));
        children.add(SizedBox(width: fontSize * 0.14));
        continue;
      }
      final Color color;
      if (_recite.isRevealed(matchCounter)) {
        color = pal.ink;
      } else if (_recite.isWrong(matchCounter)) {
        color = Colors.red.shade700; // recited incorrectly here
      } else {
        color = Colors.transparent;
      }
      matchCounter++;
      children.add(GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: ref[0] > 0 && ref[1] > 0
            ? () => showAyahActionsSheet(context, surah: ref[0], ayah: ref[1])
            : null,
        child: Text(
          w,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: TajMushafService.fontFamily,
            fontSize: fontSize,
            height: 1.0,
            color: color,
          ),
        ),
      ));
      children.add(SizedBox(width: fontSize * 0.14));
    }
    final anyHidden =
        matchStart < _recite.total && matchCounter > _recite.revealedCount;
    final row = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.rtl,
        children: children,
      ),
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        if (anyHidden)
          Positioned(
            left: 10,
            right: 10,
            bottom: fontSize * 0.1,
            child: Divider(height: 1, color: pal.faint),
          ),
        line.centered ? Center(child: row) : row,
      ],
    );
  }
}
