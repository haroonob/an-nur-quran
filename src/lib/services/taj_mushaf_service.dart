import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../data/quran_data.dart';

/// Where the Taj 16-line data pack is hosted for on-demand download.
/// The pack is three files (layout.db, words.json, indopak-nastaleeq.ttf).
/// Replace this base with your own hosting (GitHub release / CDN) before
/// publishing. Files are fetched once and cached on device.
const String kTajBaseUrl =
    'https://cdn.jsdelivr.net/gh/haroonob/hifzapp-assets@main/taj';

/// One line of a Taj Indo-Pak 16-line page.
class TajLine {
  final int lineNumber; // 1..16
  final String type; // 'ayah' | 'surah_name' | 'basmallah'
  final bool centered;
  final String text; // joined word glyphs, or header text
  final int? surah; // for surah_name lines
  final List<String> words; // individual word texts (for per-word reveal)
  final List<List<int>> refs; // per-word [surah, ayah], aligned with [words]
  const TajLine({
    required this.lineNumber,
    required this.type,
    required this.centered,
    required this.text,
    this.surah,
    this.words = const [],
    this.refs = const [],
  });
}

class TajPage {
  final int page;
  final List<TajLine> lines;
  const TajPage(this.page, this.lines);
}

/// App-wide instance.
final tajMushafService = TajMushafService();

/// Renders the Taj Company Indo-Pak 16-line Mushaf from the bundled QUL
/// layout DB + word-by-word Indo-Pak Nastaʿleeq script. Fully offline;
/// the font is bundled (family 'IndoPakTaj').
class TajMushafService {
  static const String fontFamily = 'IndoPakTaj';
  static const int linesPerPage = 16;

  Database? _db;
  List<List<dynamic>>? _words; // index = word id - 1 -> [surah, ayah, text]
  final _pageCache = <int, TajPage>{};
  int _totalPages = 548;
  bool _ready = false;
  bool _fontLoaded = false;

  int get totalPages => _totalPages;
  bool get isReady => _ready;

  Future<Directory> _packDir() async {
    final dir = await getApplicationSupportDirectory();
    final d = Directory(p.join(dir.path, 'taj'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// True once the three Taj files are present on device.
  Future<bool> isDownloaded() async {
    final d = await _packDir();
    return File(p.join(d.path, 'layout.db')).exists().then((a) async =>
        a &&
        await File(p.join(d.path, 'words.json')).exists() &&
        await File(p.join(d.path, 'indopak-nastaleeq.ttf')).exists());
  }

  /// Download the ~2.8 MB Taj data pack on demand. Safe to call repeatedly;
  /// only missing files are fetched. [onProgress] reports 0..1 overall.
  Future<void> download({void Function(double)? onProgress}) async {
    final d = await _packDir();
    const files = ['layout.db', 'words.json', 'indopak-nastaleeq.ttf'];
    for (var i = 0; i < files.length; i++) {
      final f = File(p.join(d.path, files[i]));
      if (!await f.exists()) {
        final resp = await http.get(Uri.parse('$kTajBaseUrl/${files[i]}'));
        if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) {
          throw Exception('Taj download failed for ${files[i]} '
              '(HTTP ${resp.statusCode})');
        }
        await f.writeAsBytes(resp.bodyBytes);
      }
      onProgress?.call((i + 1) / files.length);
    }
  }

  /// Load data (downloading first if needed) and register the font.
  /// Returns false if the pack is unavailable (e.g. offline, not hosted yet).
  Future<bool> init({void Function(double)? onProgress}) async {
    if (_ready) return true;
    try {
      if (!await isDownloaded()) {
        await download(onProgress: onProgress);
      }
      final d = await _packDir();

      if (!_fontLoaded) {
        final fontBytes =
            await File(p.join(d.path, 'indopak-nastaleeq.ttf')).readAsBytes();
        final loader = FontLoader(fontFamily)
          ..addFont(Future.value(ByteData.view(fontBytes.buffer)));
        await loader.load();
        _fontLoaded = true;
      }

      _db = await openDatabase(p.join(d.path, 'layout.db'), readOnly: true);
      final info = await _db!.query('info', limit: 1);
      if (info.isNotEmpty && info.first['number_of_pages'] != null) {
        _totalPages = (info.first['number_of_pages'] as num).toInt();
      }
      final raw =
          await File(p.join(d.path, 'words.json')).readAsString();
      _words = (json.decode(raw) as List).cast<List<dynamic>>();
      _ready = true;
      return true;
    } catch (_) {
      _ready = false;
      return false;
    }
  }

  Future<void> delete() async {
    _pageCache.clear();
    await _db?.close();
    _db = null;
    _words = null;
    _ready = false;
    final d = await _packDir();
    if (await d.exists()) await d.delete(recursive: true);
  }

  String _wordText(int id) {
    final w = _words;
    if (w == null || id < 1 || id > w.length) return '';
    final rec = w[id - 1];
    return rec.length >= 3 ? (rec[2] as String) : '';
  }

  /// The [surah, ayah] a word id belongs to (from words.json), or [0,0].
  List<int> _wordRef(int id) {
    final w = _words;
    if (w == null || id < 1 || id > w.length) return const [0, 0];
    final rec = w[id - 1];
    return rec.length >= 2
        ? [(rec[0] as num).toInt(), (rec[1] as num).toInt()]
        : const [0, 0];
  }

  /// First page on which [surah] appears (its header line).
  Future<int> firstPageOfSurah(int surah) async {
    if (!await init()) throw Exception('Taj data unavailable');
    final rows = await _db!.query('pages',
        columns: ['page_number'],
        where: 'line_type = ? AND surah_number = ?',
        whereArgs: ['surah_name', surah],
        orderBy: 'page_number ASC',
        limit: 1);
    if (rows.isNotEmpty) return (rows.first['page_number'] as num).toInt();
    return 1;
  }

  Future<TajPage> loadPage(int page) async {
    if (_pageCache.containsKey(page)) return _pageCache[page]!;
    if (!await init()) throw Exception('Taj data unavailable');
    final rows = await _db!.query('pages',
        where: 'page_number = ?', whereArgs: [page], orderBy: 'line_number ASC');

    final lines = <TajLine>[];
    for (final r in rows) {
      final lineNumber = (r['line_number'] as num?)?.toInt() ?? 0;
      final type = (r['line_type'] as String?) ?? 'ayah';
      final centered = ((r['is_centered'] as num?)?.toInt() ?? 0) == 1;
      if (type == 'surah_name') {
        final s = (r['surah_number'] as num?)?.toInt();
        lines.add(TajLine(
          lineNumber: lineNumber,
          type: type,
          centered: true,
          text: s != null ? 'سورة ${surahByNumber(s).nameArabic}' : 'سورة',
          surah: s,
        ));
      } else if (type == 'basmallah') {
        lines.add(TajLine(
          lineNumber: lineNumber,
          type: type,
          centered: true,
          text: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِیْمِ',
        ));
      } else {
        final first = (r['first_word_id'] as num?)?.toInt();
        final last = (r['last_word_id'] as num?)?.toInt();
        final buf = StringBuffer();
        final words = <String>[];
        final refs = <List<int>>[];
        if (first != null && last != null) {
          for (var id = first; id <= last; id++) {
            if (id != first) buf.write(' ');
            final t = _wordText(id);
            buf.write(t);
            words.add(t);
            refs.add(_wordRef(id));
          }
        }
        lines.add(TajLine(
          lineNumber: lineNumber,
          type: type,
          centered: centered,
          text: buf.toString(),
          words: words,
          refs: refs,
        ));
      }
    }
    final result = TajPage(page, lines);
    _pageCache[page] = result;
    return result;
  }
}
