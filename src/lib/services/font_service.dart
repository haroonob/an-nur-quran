import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Mushaf scripts. Each uses a different text encoding AND a different font.
enum QuranScript { uthmani, indopak }

class ScriptSpec {
  final QuranScript script;
  final String label;
  final String fontFamily;
  final String fontUrl; // remote .ttf, downloaded on demand
  final String assetTextKey; // text edition identifier (see QuranApi)
  const ScriptSpec(this.script, this.label, this.fontFamily, this.fontUrl,
      this.assetTextKey);
}

/// NOTE: replace the fontUrl values below with where you host the .ttf files.
/// Keeping fonts remote means the shipped app stays small; they download once
/// and are cached on the device.
const List<ScriptSpec> kScripts = [
  ScriptSpec(
    QuranScript.uthmani,
    'Uthmani (Arab)',
    'UthmanicHafs',
    'https://cdn.jsdelivr.net/gh/quran/quran.com-frontend-next@master/public/fonts/quran/hafs/uthmanic_hafs/v22/UthmanicHafs1Ver18.ttf',
    'uthmani',
  ),
  ScriptSpec(
    QuranScript.indopak,
    'Indo-Pak Nastaʿleeq',
    'IndoPak',
    'https://cdn.jsdelivr.net/gh/mustafa0x/pdms-saleem-quranfont@master/PDMS_Saleem_QuranFont.ttf',
    'indopak',
  ),
];

ScriptSpec specFor(QuranScript s) =>
    kScripts.firstWhere((e) => e.script == s);

/// App-wide shared instance so loaded fonts are tracked in one place.
final fontService = FontService();

/// Downloads Mushaf fonts on demand and registers them with Flutter at runtime.
class FontService {
  final _loaded = <String>{};

  Future<File> _fileFor(ScriptSpec spec) async {
    final dir = await getApplicationSupportDirectory();
    final fontsDir = Directory('${dir.path}/fonts');
    if (!await fontsDir.exists()) await fontsDir.create(recursive: true);
    return File('${fontsDir.path}/${spec.fontFamily}.ttf');
  }

  Future<bool> isDownloaded(QuranScript s) =>
      _fileFor(specFor(s)).then((f) => f.exists());

  /// Download (if needed) and load the font into the engine. Returns the
  /// font family name to use in a TextStyle.
  Future<String> ensureLoaded(QuranScript s,
      {void Function(double)? onProgress}) async {
    final spec = specFor(s);
    if (_loaded.contains(spec.fontFamily)) return spec.fontFamily;
    final file = await _fileFor(spec);

    if (!await file.exists()) {
      final req = http.Request('GET', Uri.parse(spec.fontUrl));
      final resp = await http.Client().send(req);
      if (resp.statusCode != 200) {
        throw Exception('Font download failed (${resp.statusCode})');
      }
      final total = resp.contentLength ?? 0;
      final sink = file.openWrite();
      int received = 0;
      await for (final chunk in resp.stream) {
        received += chunk.length;
        sink.add(chunk);
        if (total > 0) onProgress?.call(received / total);
      }
      await sink.close();
    }

    final bytes = await file.readAsBytes();
    final loader = FontLoader(spec.fontFamily)
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
    _loaded.add(spec.fontFamily);
    return spec.fontFamily;
  }

  Future<void> delete(QuranScript s) async {
    final f = await _fileFor(specFor(s));
    if (await f.exists()) await f.delete();
    _loaded.remove(specFor(s).fontFamily);
  }
}
