import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../data/quran_data.dart';
import '../services/quran_api.dart';
import '../services/font_service.dart';
import 'memorize_screen.dart';

/// Lets the user pick a continuous range — from (surah, ayah) to (surah, ayah),
/// possibly spanning multiple surahs — and start one memorize/recite session.
class SessionSetupScreen extends StatefulWidget {
  const SessionSetupScreen({super.key});

  @override
  State<SessionSetupScreen> createState() => _SessionSetupScreenState();
}

class _SessionSetupScreenState extends State<SessionSetupScreen> {
  final _api = QuranApi();

  int _fromSurah = 1;
  int _fromAyah = 1;
  int _toSurah = 1;
  int _toAyah = 7;

  bool _loading = false;
  String? _progress;

  bool get _valid {
    if (_fromSurah < _toSurah) return true;
    if (_fromSurah == _toSurah) return _fromAyah <= _toAyah;
    return false;
  }

  int _ayahCount(int surah) => surahByNumber(surah).ayahCount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New session')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Pick a range to recite in one session',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('It can span multiple surahs — one start, one end.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 20),

          _rangeCard(
            label: 'From',
            surah: _fromSurah,
            ayah: _fromAyah,
            onSurah: (v) => setState(() {
              _fromSurah = v;
              if (_fromAyah > _ayahCount(v)) _fromAyah = 1;
            }),
            onAyah: (v) => setState(() => _fromAyah = v),
          ),
          const SizedBox(height: 12),
          _rangeCard(
            label: 'To',
            surah: _toSurah,
            ayah: _toAyah,
            onSurah: (v) => setState(() {
              _toSurah = v;
              if (_toAyah > _ayahCount(v)) _toAyah = _ayahCount(v);
            }),
            onAyah: (v) => setState(() => _toAyah = v),
          ),
          const SizedBox(height: 24),

          if (!_valid)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('The end must come after the start.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),

          if (_loading) ...[
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            Center(
                child: Text(_progress ?? 'Loading…',
                    style: Theme.of(context).textTheme.bodySmall)),
          ] else
            FilledButton.icon(
              onPressed: _valid ? _start : null,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start session'),
            ),
        ],
      ),
    );
  }

  Widget _rangeCard({
    required String label,
    required int surah,
    required int ayah,
    required ValueChanged<int> onSurah,
    required ValueChanged<int> onAyah,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _dropdown<int>(
                    label: 'Surah',
                    value: surah,
                    items: [
                      for (final s in kSurahs)
                        DropdownMenuItem(
                            value: s.number,
                            child: Text('${s.number}. ${s.nameEnglish}',
                                overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: onSurah,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: _dropdown<int>(
                    label: 'Ayah',
                    value: ayah,
                    items: [
                      for (int a = 1; a <= _ayahCount(surah); a++)
                        DropdownMenuItem(value: a, child: Text('$a')),
                    ],
                    onChanged: onAyah,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T> onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items,
          onChanged: (v) => v == null ? null : onChanged(v),
        ),
      ),
    );
  }

  Future<void> _start() async {
    final settings = context.read<AppState>().settings;
    final script = QuranScript.values[settings.scriptIndex];
    final spec = specFor(script);
    setState(() {
      _loading = true;
      _progress = 'Preparing…';
    });
    try {
      String? family;
      try {
        family = await fontService.ensureLoaded(script);
      } catch (_) {
        family = null; // fall back to system font
      }
      final items = await _api.getRange(
        fromSurah: _fromSurah,
        fromAyah: _fromAyah,
        toSurah: _toSurah,
        toAyah: _toAyah,
        edition: kReciters[settings.reciterIndex].edition,
        script: spec.assetTextKey,
        onProgress: (done, total) {
          if (mounted) {
            setState(() => _progress = 'Loading surahs ($done/$total)…');
          }
        },
      );
      if (!mounted) return;
      final fromInfo = surahByNumber(_fromSurah);
      final toInfo = surahByNumber(_toSurah);
      final title = _fromSurah == _toSurah
          ? '${fromInfo.nameEnglish} $_fromAyah–$_toAyah'
          : '${fromInfo.nameEnglish} $_fromAyah → ${toInfo.nameEnglish} $_toAyah';
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              MemorizeScreen(items: items, title: title, fontFamily: family),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _progress = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not load the range: $e')));
      }
    }
  }
}
