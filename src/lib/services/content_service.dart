import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Downloadable translation editions (fawazahmed0 Quran API, public jsDelivr CDN).
/// Each whole-edition file is ~1–2 MB and is cached on device after first download.
class TranslationEdition {
  final String id; // fawazahmed0 edition identifier
  final String name; // display name
  final String language;
  final bool rtl;
  final String author;
  const TranslationEdition(
      this.id, this.name, this.language, this.author, this.rtl);
}

/// One result from a translation full-text search.
class TranslationHit {
  final int surah;
  final int ayah;
  final String text;
  const TranslationHit(this.surah, this.ayah, this.text);
}

/// Tafsir editions (quran.com API v4). Fetched per-ayah on demand and cached.
class TafsirEdition {
  final int id; // quran.com tafsir id
  final String name;
  final String language;
  final bool rtl;
  final String author;
  const TafsirEdition(
      this.id, this.name, this.language, this.author, this.rtl);
}

/// Translations offered in-app. All are freely redistributable copies hosted by
/// the fawazahmed0 Quran API / Quranic Universal Library projects.
const List<TranslationEdition> kTranslations = [
  // Mufti Taqi Usmani — "Aasaan Tarjuma" (Urdu) and "The Noble Qur'an" (English)
  TranslationEdition('urd-muhammadtaqiusm', 'Asan Tarjuma — Taqi Usmani',
      'Urdu', 'Mufti Muhammad Taqi Usmani', true),
  TranslationEdition('eng-muftitaqiusmani', 'The Noble Quran — Taqi Usmani',
      'English', 'Mufti Muhammad Taqi Usmani', false),
  // Major languages
  TranslationEdition('eng-ummmuhammad', 'Saheeh International', 'English',
      'Umm Muhammad', false),
  TranslationEdition('urd-abulaalamaududi', 'Tafhim — Maududi', 'Urdu',
      'Abul Aʿla Maududi', true),
  TranslationEdition('ara-quranindopak', 'Arabic (Indo-Pak script)', 'Arabic',
      'Mushaf', true),
  TranslationEdition('fra-muhammadhamidul', 'Hamidullah', 'French',
      'Muhammad Hamidullah', false),
  TranslationEdition('ind-indonesianislam', 'Kemenag', 'Indonesian',
      'Indonesian Islamic Affairs Ministry', false),
  TranslationEdition('spa-muhammadisagarc', 'Isa Garcia', 'Spanish',
      'Muhammad Isa Garcia', false),
  TranslationEdition('ben-abubakrzakaria', 'Abu Bakr Zakaria', 'Bengali',
      'Abu Bakr Zakaria', false),
  TranslationEdition('tur-diyanetisleri', 'Diyanet', 'Turkish',
      'Diyanet Isleri', false),
  TranslationEdition('hin-suhelfarooqkhan', 'Suhel Farooq Khan', 'Hindi',
      'Suhel Farooq Khan & Saifur Rahman Nadwi', false),
  TranslationEdition('deu-frankbubenheima', 'Bubenheim & Elyas', 'German',
      'Frank Bubenheim & Nadeem Elyas', false),
  TranslationEdition('rus-elmirkuliev', 'Kuliev', 'Russian', 'Elmir Kuliev',
      false),
  TranslationEdition('zho-majian', 'Ma Jian', 'Chinese', 'Muhammad Ma Jian',
      false),
];

/// Tafsir offered in-app (quran.com API v4).
const List<TafsirEdition> kTafsirs = [
  TafsirEdition(169, 'Ibn Kathir (Abridged)', 'English', 'Hafiz Ibn Kathir',
      false),
  TafsirEdition(168, "Maʿarif al-Qur'an", 'English', 'Mufti Muhammad Shafi',
      false),
  TafsirEdition(817, 'Tazkirul Quran', 'English', 'Maulana Wahiduddin Khan',
      false),
  TafsirEdition(160, 'Tafsir Ibn Kathir', 'Urdu', 'Hafiz Ibn Kathir', true),
  TafsirEdition(159, 'Bayan ul Quran', 'Urdu', 'Dr. Israr Ahmad', true),
  TafsirEdition(14, 'Tafsir Ibn Kathir', 'Arabic', 'Hafiz Ibn Kathir', true),
  TafsirEdition(16, 'Tafsir Muyassar', 'Arabic', 'King Fahd Complex', true),
];

TranslationEdition? translationById(String id) {
  for (final t in kTranslations) {
    if (t.id == id) return t;
  }
  return null;
}

TafsirEdition? tafsirById(int id) {
  for (final t in kTafsirs) {
    if (t.id == id) return t;
  }
  return null;
}

/// Downloads and caches translation & tafsir content on device.
class ContentService {
  ContentService._();
  static final ContentService instance = ContentService._();

  static const String _translationBase =
      'https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions';
  static const String _tafsirBase = 'https://api.quran.com/api/v4/tafsirs';

  Directory? _root;
  // In-memory cache: editionId -> { "surah:ayah" -> text }
  final Map<String, Map<String, String>> _loaded = {};
  // In-memory tafsir cache: "tafsirId:surah:ayah" -> html
  final Map<String, String> _tafsirMem = {};

  Future<Directory> _dir() async {
    if (_root != null) return _root!;
    final base = await getApplicationSupportDirectory();
    final d = Directory(p.join(base.path, 'content'));
    if (!await d.exists()) await d.create(recursive: true);
    _root = d;
    return d;
  }

  Future<File> _translationFile(String id) async =>
      File(p.join((await _dir()).path, 'tr_$id.json'));

  Future<File> _tafsirFile(int id) async =>
      File(p.join((await _dir()).path, 'tafsir_$id.json'));

  // ---- Translations (whole-edition download) ----

  Future<bool> isTranslationDownloaded(String id) async =>
      (await _translationFile(id)).exists();

  Future<int> translationSize(String id) async {
    final f = await _translationFile(id);
    return await f.exists() ? await f.length() : 0;
  }

  Future<void> downloadTranslation(String id) async {
    final res = await http
        .get(Uri.parse('$_translationBase/$id.json'))
        .timeout(const Duration(seconds: 60));
    if (res.statusCode != 200) {
      throw Exception('Download failed (${res.statusCode})');
    }
    // Validate it parses before writing.
    final data = jsonDecode(res.body);
    final list = data['quran'];
    if (list is! List || list.isEmpty) {
      throw Exception('Unexpected translation format');
    }
    final f = await _translationFile(id);
    await f.writeAsString(res.body);
    _loaded.remove(id);
  }

  Future<void> deleteTranslation(String id) async {
    final f = await _translationFile(id);
    if (await f.exists()) await f.delete();
    _loaded.remove(id);
  }

  Future<Map<String, String>> _load(String id) async {
    if (_loaded.containsKey(id)) return _loaded[id]!;
    final f = await _translationFile(id);
    if (!await f.exists()) {
      throw Exception('Translation not downloaded');
    }
    final data = jsonDecode(await f.readAsString());
    final map = <String, String>{};
    for (final a in (data['quran'] as List)) {
      map['${a['chapter']}:${a['verse']}'] = a['text'] as String;
    }
    _loaded[id] = map;
    return map;
  }

  /// Translation text for a single ayah, or null if not downloaded.
  Future<String?> translationForAyah(String id, int surah, int ayah) async {
    if (!await isTranslationDownloaded(id)) return null;
    final map = await _load(id);
    return map['$surah:$ayah'];
  }

  /// All translation lines for a surah in ayah order, or null if not downloaded.
  Future<List<String>?> translationForSurah(String id, int surah) async {
    if (!await isTranslationDownloaded(id)) return null;
    final map = await _load(id);
    final out = <String>[];
    var n = 1;
    while (map.containsKey('$surah:$n')) {
      out.add(map['$surah:$n']!);
      n++;
    }
    return out;
  }

  /// Full-text search within a downloaded translation edition. Returns matches
  /// in ayah order (surah, ayah, text), capped at [limit]. Empty if the edition
  /// is not downloaded.
  Future<List<TranslationHit>> searchTranslation(String id, String query,
      {int limit = 200}) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty || !await isTranslationDownloaded(id)) return const [];
    final map = await _load(id);
    final out = <TranslationHit>[];
    for (final e in map.entries) {
      if (e.value.toLowerCase().contains(q)) {
        final parts = e.key.split(':');
        out.add(TranslationHit(
            int.parse(parts[0]), int.parse(parts[1]), e.value));
        if (out.length >= limit) break;
      }
    }
    out.sort((a, b) =>
        a.surah != b.surah ? a.surah - b.surah : a.ayah - b.ayah);
    return out;
  }

  // ---- Tafsir (per-ayah, cached to disk) ----

  Future<Map<String, String>> _tafsirDisk(int id) async {
    final f = await _tafsirFile(id);
    if (!await f.exists()) return {};
    try {
      final m = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      return m.map((k, v) => MapEntry(k, v as String));
    } catch (_) {
      return {};
    }
  }

  Future<void> _tafsirPersist(int id, Map<String, String> m) async {
    final f = await _tafsirFile(id);
    await f.writeAsString(jsonEncode(m));
  }

  /// Tafsir HTML for an ayah. Returns cached copy offline, else fetches once.
  Future<String> tafsirForAyah(int tafsirId, int surah, int ayah) async {
    final memKey = '$tafsirId:$surah:$ayah';
    if (_tafsirMem.containsKey(memKey)) return _tafsirMem[memKey]!;
    final disk = await _tafsirDisk(tafsirId);
    final diskKey = '$surah:$ayah';
    if (disk.containsKey(diskKey)) {
      _tafsirMem[memKey] = disk[diskKey]!;
      return disk[diskKey]!;
    }
    final res = await http
        .get(Uri.parse('$_tafsirBase/$tafsirId/by_ayah/$surah:$ayah'))
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) {
      throw Exception('Tafsir fetch failed (${res.statusCode})');
    }
    final data = jsonDecode(res.body);
    final text = (data['tafsir']?['text'] as String?) ?? '';
    disk[diskKey] = text;
    await _tafsirPersist(tafsirId, disk);
    _tafsirMem[memKey] = text;
    return text;
  }

  Future<int> tafsirCachedCount(int id) async =>
      (await _tafsirDisk(id)).length;

  Future<void> deleteTafsirCache(int id) async {
    final f = await _tafsirFile(id);
    if (await f.exists()) await f.delete();
    _tafsirMem.removeWhere((k, _) => k.startsWith('$id:'));
  }
}
