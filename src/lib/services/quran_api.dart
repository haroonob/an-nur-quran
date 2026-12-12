import 'dart:convert';
import 'package:http/http.dart' as http;

/// A single ayah with its Arabic text and audio URL.
class Ayah {
  final int numberInSurah;
  final String text;
  final String audioUrl;
  final int ruku; // global ruku number (1..558)
  final bool rukuStart; // true if this ayah begins a new ruku
  Ayah({
    required this.numberInSurah,
    required this.text,
    required this.audioUrl,
    this.ruku = 0,
    this.rukuStart = false,
  });
}

/// An ayah within a (possibly multi-surah) recitation session.
class SessionAyah {
  final int surah;
  final int ayah;
  final String text;
  final String audioUrl;
  SessionAyah({
    required this.surah,
    required this.ayah,
    required this.text,
    required this.audioUrl,
  });
}

/// Reciters available for audio (alquran.cloud edition identifiers).
class Reciter {
  final String name;
  final String edition;
  const Reciter(this.name, this.edition);
}

const List<Reciter> kReciters = [
  Reciter('Alafasy', 'ar.alafasy'),
  Reciter('Abdul Basit (Murattal)', 'ar.abdulbasitmurattal'),
  Reciter('Al-Husary', 'ar.husary'),
  Reciter('Al-Sudais', 'ar.abdurrahmaansudais'),
  Reciter('Minshawi', 'ar.minshawi'),
];

/// Fetches Quran text + audio from free public APIs.
/// Text is small and cached in memory after first fetch, per script.
class QuranApi {
  static const _base = 'https://api.alquran.cloud/v1';
  // key = "surah:script"
  final _textCache = <String, List<String>>{};

  Future<List<Ayah>> getSurah(int surah,
      {required String edition, String script = 'uthmani'}) async {
    final texts = await _getText(surah, script);
    final audio = await _getAudioUrls(surah, edition);
    final ruku = await _getRuku(surah); // keyed by ayah index; same for any script
    return [
      for (int i = 0; i < texts.length; i++)
        Ayah(
          numberInSurah: i + 1,
          text: texts[i],
          audioUrl: i < audio.length ? audio[i] : '',
          ruku: i < ruku.length ? ruku[i] : 0,
          rukuStart: i < ruku.length &&
              (i == 0 ? false : ruku[i] != ruku[i - 1]),
        )
    ];
  }

  final _rukuCache = <int, List<int>>{};

  /// Per-ayah global ruku numbers for a surah (from alquran.cloud metadata).
  /// Ruku boundaries are the same regardless of script, so this is reused for
  /// Indo-Pak too. Failures are non-fatal (returns empty → no ruku markers).
  Future<List<int>> _getRuku(int surah) async {
    if (_rukuCache.containsKey(surah)) return _rukuCache[surah]!;
    try {
      final res = await http
          .get(Uri.parse('$_base/surah/$surah/quran-uthmani'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body)['data'];
      final list = (data['ayahs'] as List)
          .map((a) => (a['ruku'] ?? 0) as int)
          .toList();
      _rukuCache[surah] = list;
      return list;
    } catch (_) {
      return [];
    }
  }

  /// Fetch a continuous range spanning one or more surahs as a single list,
  /// for a one-session recitation from (fromSurah:fromAyah) to (toSurah:toAyah).
  Future<List<SessionAyah>> getRange({
    required int fromSurah,
    required int fromAyah,
    required int toSurah,
    required int toAyah,
    required String edition,
    String script = 'uthmani',
    void Function(int done, int total)? onProgress,
  }) async {
    final out = <SessionAyah>[];
    final total = toSurah - fromSurah + 1;
    for (int s = fromSurah; s <= toSurah; s++) {
      final ayahs = await getSurah(s, edition: edition, script: script);
      final start = (s == fromSurah) ? fromAyah : 1;
      final end = (s == toSurah) ? toAyah : ayahs.length;
      for (int a = start; a <= end && a <= ayahs.length; a++) {
        final ay = ayahs[a - 1];
        out.add(SessionAyah(
            surah: s, ayah: a, text: ay.text, audioUrl: ay.audioUrl));
      }
      onProgress?.call(s - fromSurah + 1, total);
    }
    return out;
  }

  Future<List<String>> _getText(int surah, String script) async {
    final key = '$surah:$script';
    if (_textCache.containsKey(key)) return _textCache[key]!;
    final List<String> ayahs;
    if (script == 'indopak') {
      ayahs = await _getIndoPakText(surah);
    } else {
      final res = await http
          .get(Uri.parse('$_base/surah/$surah/quran-uthmani'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw Exception('Failed to load surah text (${res.statusCode})');
      }
      final data = jsonDecode(res.body)['data'];
      ayahs = (data['ayahs'] as List).map((a) => a['text'] as String).toList();
    }
    _textCache[key] = ayahs;
    return ayahs;
  }

  /// Indo-Pak script text from the fawazahmed0 Quran API (public CDN).
  Future<List<String>> _getIndoPakText(int surah) async {
    final res = await http
        .get(Uri.parse(
            'https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions/ara-quranindopak/$surah.json'))
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw Exception('Failed to load Indo-Pak text (${res.statusCode})');
    }
    final data = jsonDecode(res.body);
    return (data['ayahs'] as List).map((a) => a['text'] as String).toList();
  }

  /// Per-ayah audio URLs for a surah in any alquran.cloud audio edition —
  /// a reciter, or a recorded audio *translation* (e.g. en.walk, ur.khan).
  /// Returns [] if the edition has no audio for this surah.
  Future<List<String>> getAudioUrls(int surah, String edition) =>
      _getAudioUrls(surah, edition);

  Future<List<String>> _getAudioUrls(int surah, String edition) async {
    try {
      final res = await http
          .get(Uri.parse('$_base/surah/$surah/$edition'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body)['data'];
      return (data['ayahs'] as List)
          .map((a) => (a['audio'] ?? '') as String)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
