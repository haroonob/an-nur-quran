import 'package:flutter/material.dart';

import '../services/mushaf_service.dart';

/// Reading mode on a Mushaf page — both share the exact same page layout.
/// Nazra: text is visible to read along. Hifz: text is hidden; recite from
/// memory and tap a line to reveal it.
enum MushafReadMode { nazra, hifz }

/// Renders the standard King Fahd (Madinah) 604-page Mushaf, 15 lines per page,
/// using the per-page QCF v1 glyph fonts. Swipe or tap arrows to turn pages.
class MushafPageScreen extends StatefulWidget {
  final int initialPage; // 1..604
  final String? title;
  const MushafPageScreen({super.key, this.initialPage = 1, this.title});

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

  MushafReadMode _mode = MushafReadMode.nazra;

  @override
  Widget build(BuildContext context) {
    final hifz = _mode == MushafReadMode.hifz;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? 'Mushaf · page $_page'),
        centerTitle: true,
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
  final Set<int> _revealed = {}; // ayah-line indices revealed in Hifz mode

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = mushafService.loadPage(widget.page);
  }

  @override
  void didUpdateWidget(_MushafPageView old) {
    super.didUpdateWidget(old);
    // Leaving Hifz mode (or re-entering) starts with everything hidden again.
    if (old.hifz != widget.hifz) _revealed.clear();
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

  Widget _buildPage(BuildContext context, MushafPage mp) {
    return LayoutBuilder(builder: (context, c) {
      // 15 text lines + a little chrome; size glyphs to fill the height.
      final lineHeight = (c.maxHeight - 24) / 15;
      final fontSize = lineHeight * 0.62;
      final cs = Theme.of(context).colorScheme;
      return Container(
        color: cs.surface,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final entry in mp.lines.asMap().entries)
              SizedBox(
                height: lineHeight,
                child: _line(context, mp, entry.value, entry.key, fontSize, cs),
              ),
          ],
        ),
      );
    });
  }

  Widget _line(BuildContext context, MushafPage mp, MushafLine line,
      int index, double fontSize, ColorScheme cs) {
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
          style: TextStyle(fontSize: fontSize * 0.8, color: cs.onSurface),
        ),
      );
    }
    // A justified ayah line: words spread edge-to-edge, RTL.
    final text = line.words.map((w) => w.glyph).join(' ');
    final hidden = widget.hifz && !_revealed.contains(index);
    final lineWidget = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: mp.fontFamily,
              fontSize: fontSize,
              height: 1.0,
              // Transparent keeps the exact page layout while hiding the words.
              color: hidden ? Colors.transparent : cs.onSurface,
            ),
          ),
        ],
      ),
    );
    if (!widget.hifz) return lineWidget;
    // In Hifz mode: tap a line to reveal it (recite from memory first).
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() {
        if (!_revealed.remove(index)) _revealed.add(index);
      }),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (hidden)
            Positioned(
              left: 12,
              right: 12,
              bottom: fontSize * 0.1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                        color: cs.outlineVariant,
                        width: 1,
                        style: BorderStyle.solid),
                  ),
                ),
                child: const SizedBox(height: 1),
              ),
            ),
          lineWidget,
        ],
      ),
    );
  }
}
