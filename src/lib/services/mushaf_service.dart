import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/quran_data.dart';

/// A single word (glyph) on a Mushaf page.
class MushafWord {
  final String glyph; // PUA glyph string for this page's QCF font
  final int surah;
  final int ayah;
  final bool isEnd; // true for the ayah-number end marker glyph
  final String text; // plain Uthmani text (for speech matching), '' for markers
  const MushafWord(this.glyph, this.surah, this.ayah, this.isEnd,
      {this.text = ''});
}

/// One physical line of a Mushaf page.
class MushafLine {
  final int lineNumber; // 1..15
  final List<MushafWord> words;
  final String type; // 'ayah' | 'surah_name' | 'basmallah'
  final String? centeredText; // for surah_name / basmallah lines
  final int? surah; // surah this header introduces
  const MushafLine({
    required this.lineNumber,
    required this.words,
    this.type = 'ayah',
    this.centeredText,
    this.surah,
  });
}

/// A fully laid-out King Fahd (QCF v1) Mushaf page.
class MushafPage {
  final int page; // 1..604
  final String fontFamily; // QCF_P{page}
  final List<MushafLine> lines;
  const MushafPage(this.page, this.fontFamily, this.lines);
}

/// App-wide instance.
final mushafService = MushafService();

/// Renders the standard 604-page King Fahd (Madinah) Mushaf, 15 lines/page,
/// using quran.com's QCF v1 per-page glyph fonts. Layout + fonts are fetched
/// on demand and cached on device, so the shipped app stays small.
class MushafService {
  static const int totalPages = 604;

  final _loadedFonts = <String>{};
  final _pageCache = <int, MushafPage>{};

  // ---- Fonts --------------------------------------------------------------

  Future<File> _fontFile(int page) async {
    final dir = await getApplicationSupportDirectory();
    final d = Directory('${dir.path}/qcf');
    if (!await d.exists()) await d.create(recursive: true);
    return File('${d.path}/p$page.ttf');
  }

  String fontFamilyFor(int page) => 'QCF_P$page';

  Future<String> ensureFont(int page) async {
    final family = fontFamilyFor(page);
    if (_loadedFonts.contains(family)) return family;
    final file = await _fontFile(page);
    if (!await file.exists()) {
      final urls = [
        'https://quran.com/fonts/quran/hafs/v1/ttf/p$page.ttf',
        'https://cdn.jsdelivr.net/gh/quran/quran.com-frontend-next@master/public/fonts/quran/hafs/v1/ttf/p$page.ttf',
      ];
      Object? lastErr;
      var ok = false;
      for (final u in urls) {
        try {
          final resp = await http.get(Uri.parse(u));
          if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
            await file.writeAsBytes(resp.bodyBytes);
            ok = true;
            break;
          }
          lastErr = 'HTTP ${resp.statusCode}';
        } catch (e) {
          lastErr = e;
        }
      }
      if (!ok) throw Exception('Font download failed for page $page: $lastErr');
    }
    final bytes = await file.readAsBytes();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
    _loadedFonts.add(family);
    return family;
  }

  // ---- Layout -------------------------------------------------------------

  /// Which pages a surah spans, e.g. surah 11 -> [221, 235].
  Future<List<int>> pagesForSurah(int surah) async {
    final resp = await http
        .get(Uri.parse('https://api.quran.com/api/v4/chapters/$surah'));
    if (resp.statusCode != 200) {
      throw Exception('chapter lookup failed (${resp.statusCode})');
    }
    final j = json.decode(resp.body) as Map<String, dynamic>;
    final pages = (j['chapter']?['pages'] as List?)?.cast<num>() ?? const [];
    if (pages.isEmpty) return const [1];
    return [pages.first.toInt(), pages.last.toInt()];
  }

  /// Fetch and lay out one Mushaf page (QCF v1 / mushaf=1, 604-page Madinah).
  Future<MushafPage> loadPage(int page) async {
    if (_pageCache.containsKey(page)) return _pageCache[page]!;
    final family = await ensureFont(page);

    final url = Uri.parse(
      'https://api.quran.com/api/v4/verses/by_page/$page'
      '?words=true&per_page=all&mushaf=1'
      '&word_fields=code_v1,line_number,char_type_name,text_uthmani',
    );
    final resp = await http.get(url);
    if (resp.statusCode != 200) {
      throw Exception('page $page layout failed (${resp.statusCode})');
    }
    final j = json.decode(resp.body) as Map<String, dynamic>;
    final verses = (j['verses'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    // Group words by line number.
    final byLine = <int, List<MushafWord>>{};
    // Track the first ayah that begins on each line, to place surah headers.
    final lineFirstAyah = <int, List<int>>{}; // line -> [surah, ayah]

    for (final v in verses) {
      final key = (v['verse_key'] as String? ?? '0:0').split(':');
      final surah = int.tryParse(key[0]) ?? 0;
      final ayah = int.tryParse(key.length > 1 ? key[1] : '0') ?? 0;
      final words = (v['words'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      for (final w in words) {
        final line = (w['line_number'] as num?)?.toInt() ?? 1;
        final glyph =
            (w['code_v1'] as String?) ?? (w['text'] as String?) ?? '';
        if (glyph.isEmpty) continue;
        final isEnd = (w['char_type_name'] as String?) == 'end';
        final wtext = (w['text_uthmani'] as String?) ?? '';
        byLine.putIfAbsent(line, () => []).add(
              MushafWord(glyph, surah, ayah, isEnd, text: wtext),
            );
        lineFirstAyah.putIfAbsent(line, () => [surah, ayah]);
      }
    }

    final lineNumbers = byLine.keys.toList()..sort();
    final lines = <MushafLine>[];
    var prevSurah = -1;
    // Figure out the surah in play as the page opens.
    if (lineNumbers.isNotEmpty) {
      prevSurah = lineFirstAyah[lineNumbers.first]![0];
    }
    var seenPrev = false;

    for (final ln in lineNumbers) {
      final first = lineFirstAyah[ln]!;
      final surah = first[0];
      final ayah = first[1];
      // Insert a centered surah-name header + basmallah when a new surah
      // starts on this line (ayah 1), except al-Fatiha/at-Tawbah basmallah.
      if (seenPrev && surah != prevSurah && ayah == 1) {
        final info = surahByNumber(surah);
        lines.add(MushafLine(
          lineNumber: ln,
          words: const [],
          type: 'surah_name',
          centeredText: info.nameArabic,
          surah: surah,
        ));
        if (surah != 1 && surah != 9) {
          lines.add(const MushafLine(
            lineNumber: 0,
            words: [],
            type: 'basmallah',
            centeredText: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
          ));
        }
      }
      lines.add(MushafLine(lineNumber: ln, words: byLine[ln]!, type: 'ayah'));
      prevSurah = surah;
      seenPrev = true;
    }

    final result = MushafPage(page, family, lines);
    _pageCache[page] = result;
    return result;
  }
}
